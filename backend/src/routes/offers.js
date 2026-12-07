const router=require("express").Router();
const multer=require("multer");
const path=require("path");
const fs=require("fs");
const {z}=require("zod");
const {tables,id,values}=require("../store");
const {auth,allow}=require("../middleware/auth");
const schema=z.object({title:z.string().min(2),description:z.string().optional(),type:z.enum(["donation","discounted"]),total_portions:z.number().int().positive(),unit_price_minor:z.number().int().nonnegative(),currency:z.literal("EGP").default("EGP"),category_id:z.string(),city_id:z.string(),prepared_at:z.string().datetime({offset:true}),expires_at:z.string().datetime({offset:true}),pickup_address:z.string(),fulfillment:z.array(z.enum(["pickup","delivery"])).min(1),photo_file_id:z.string().optional()});
const uploadDir=process.env.UPLOAD_DIR||"uploads"; fs.mkdirSync(uploadDir,{recursive:true});
const upload=multer({dest:uploadDir,limits:{fileSize:(Number(process.env.MAX_UPLOAD_MB)||5)*1024*1024},fileFilter:(_req,file,cb)=>{
  const ok=["image/jpeg","image/png","application/pdf"].includes(file.mimetype); cb(ok?null:Object.assign(new Error("Unsupported media type"),{status:415,code:"unsupported_media_type",expose:true}),ok);
}});
function verifyUpload(req,res,next) {
 if (!req.file) return next();
 const fd = fs.openSync(req.file.path, "r");
 const bytes = Buffer.alloc(8);
 try { fs.readSync(fd, bytes, 0, 8, 0); } finally { fs.closeSync(fd); }
 const valid = req.file.mimetype === "image/jpeg" ? bytes.subarray(0,3).equals(Buffer.from([255,216,255])) : req.file.mimetype === "image/png" ? bytes.equals(Buffer.from([137,80,78,71,13,10,26,10])) : bytes.subarray(0,5).toString() === "%PDF-";
 if (!valid || (["/media", "/me/photo"].includes(req.path) && req.file.mimetype === "application/pdf")) {
  fs.unlinkSync(req.file.path);
  return res.status(415).json({error:{code:"unsupported_media_type",message:"File content must match an accepted image/document type",request_id:req.id}});
 }
 next();
}
router.use("/registration/uploads", require("express-rate-limit")({windowMs:15*60*1000,limit:30}));
async function persistUpload(req,res,next) {
 if (!req.file || !require('../store').cloud) return next();
 try {
  const object = `${id('upload')}`;
  await require('../cloud').cloudRequest(`/storage/v1/object/rebite-private/${object}`, {
   method:'POST', headers:{'Content-Type':req.file.mimetype}, body:fs.readFileSync(req.file.path),
  });
  req.file.storage_key=object;
  next();
 } catch(error) { next(error); }
 finally { fs.rmSync(req.file.path,{force:true}); }
}
function fileLocation(file) { return file.storage_key ? {storage_key:file.storage_key} : {path:file.path}; }
router.get("/media/:id",auth,async(req,res,next)=>{
 try {
 const file=tables.uploads.get(req.params.id);
 if(!file || !(file.purpose==="meal_photo" || file.purpose==="profile_photo" && file.owner_id===req.user.id))return res.status(404).json({error:{code:"not_found",message:"Image not found",request_id:req.id}});
 if(file.storage_key) {
  const response=await require('../cloud').cloudRequest(`/storage/v1/object/authenticated/rebite-private/${encodeURIComponent(file.storage_key)}`);
  return res.type(file.mimetype).send(Buffer.from(await response.arrayBuffer()));
 }
 res.type(file.mimetype).sendFile(path.resolve(file.path));
 } catch(error) { next(error); }
});
router.post("/me/photo",auth,upload.single("file"),verifyUpload,persistUpload,(req,res)=>{
 if(!req.file)return res.status(400).json({error:{code:"file_required",message:"file is required"}});
 const file_id=id("avatar");
 tables.uploads.set(file_id,{file_id,owner_id:req.user.id,purpose:"profile_photo",...fileLocation(req.file),mimetype:req.file.mimetype});
 req.user.photo_file_id=file_id;
 res.status(201).json({file_id});
});
router.delete("/me/photo",auth,(req,res)=>{delete req.user.photo_file_id;res.status(204).end();});
router.post("/registration/uploads",upload.single("file"),verifyUpload,persistUpload,(req,res)=>{
  if(!req.file) return res.status(400).json({error:{code:"file_required",message:"file is required",request_id:req.id}});
  const file_id=id("file"), draft_token=req.headers["x-registration-draft"]||id("draft");
  tables.uploads.set(file_id,{file_id,draft_token,purpose:req.body.purpose,...fileLocation(req.file),mimetype:req.file.mimetype,expires_at:Date.now()+86400000});
  res.status(201).json({file_id,draft_token,expires_at:new Date(Date.now()+86400000).toISOString()});
});
router.post("/media",auth,allow("provider"),upload.single("file"),verifyUpload,persistUpload,(req,res)=>{
  if(!req.file) return res.status(400).json({error:{code:"file_required",message:"file is required",request_id:req.id}});
  const file_id=id("img"); tables.uploads.set(file_id,{file_id,owner_id:req.user.id,purpose:"meal_photo",...fileLocation(req.file),mimetype:req.file.mimetype});
  res.status(201).json({file_id,url:`/api/v1/media/${file_id}`});
});
router.get("/offers",auth,allow("customer","charity"),(req,res)=>{
  let list=values("offers").filter(o=>o.status==="published" && o.expires_at>Date.now() && o.available_portions>0 && tables.users.get(o.provider_id)?.status==="active");
  for(const k of ["type","city_id","category_id","provider_id"]) if(req.query[k]) list=list.filter(o=>o[k]===req.query[k]);
  if(req.query.q) list=list.filter(o=>o.title.toLowerCase().includes(String(req.query.q).toLowerCase()));
  res.json({items:list.slice(0,Math.min(100,Math.max(1,Number(req.query.limit)||20))).map(o=>({...o,provider_name:tables.users.get(o.provider_id)?.profile?.name || tables.users.get(o.provider_id)?.full_name})),next_cursor:null});
});
router.get("/offers/:id",auth,(req,res)=>{const o=tables.offers.get(req.params.id); if(!o)return res.status(404).json({error:{code:"not_found",message:"Offer not found",request_id:req.id}});res.json(o);});
router.post("/offers",auth,allow("provider"),(req,res)=>{
  const parsed=schema.safeParse(req.body); if(!parsed.success)return res.status(422).json({error:{code:"validation_failed",message:"Check the form",fields:parsed.error.flatten().fieldErrors,request_id:req.id}});
  const d=parsed.data; if((d.type==="donation"&&d.unit_price_minor!==0)||(d.type==="discounted"&&d.unit_price_minor<=0))return res.status(422).json({error:{code:"invalid_price_for_offer_type",message:"Donation must be free and discounted offer must have a positive price",request_id:req.id}});
  if (Date.parse(d.expires_at) <= Date.now() || Date.parse(d.prepared_at) >= Date.parse(d.expires_at)) return res.status(422).json({error:{code:"invalid_dates",message:"Expiry must be in the future and after preparation",request_id:req.id}});
  if (d.photo_file_id && tables.uploads.get(d.photo_file_id)?.owner_id !== req.user.id) return res.status(422).json({error:{code:"invalid_photo",message:"Photo must belong to provider",request_id:req.id}});
  const offer={...d,id:id("off"),provider_id:req.user.id,status:"published",available_portions:d.total_portions,expires_at:Date.parse(d.expires_at)};
  tables.offers.set(offer.id,offer);res.status(201).json({id:offer.id,status:offer.status,available_portions:offer.available_portions});
});
router.patch("/offers/:id",auth,allow("provider"),(req,res)=>{
 const o=tables.offers.get(req.params.id);if(!o||o.provider_id!==req.user.id)return res.status(404).json({error:{code:"not_found",message:"Offer not found",request_id:req.id}});
 const parsed = schema.partial().strict().safeParse(req.body);
 if (!parsed.success) return res.status(422).json({error:{code:"validation_failed",message:"Invalid offer fields",request_id:req.id}});
 const d = parsed.data;
 const committed = o.total_portions - o.available_portions;
 if (d.total_portions !== undefined && d.total_portions < committed) return res.status(409).json({error:{code:"committed_quantity_conflict",message:"Cannot reduce below committed portions",request_id:req.id}});
 const updated = {...o,...d,expires_at:d.expires_at ? Date.parse(d.expires_at) : o.expires_at};
 if (updated.expires_at <= Date.now() || Date.parse(updated.prepared_at) >= updated.expires_at || (updated.type === "donation" ? updated.unit_price_minor !== 0 : updated.unit_price_minor <= 0)) return res.status(422).json({error:{code:"validation_failed",message:"Invalid price or dates",request_id:req.id}});
 if (d.photo_file_id && tables.uploads.get(d.photo_file_id)?.owner_id !== req.user.id) return res.status(422).json({error:{code:"invalid_photo",message:"Photo must belong to provider",request_id:req.id}});
 Object.assign(o,updated,{available_portions:updated.total_portions-committed});res.json(o);
});
router.post("/offers/:id/availability",auth,allow("provider"),(req,res)=>{
 const offer=tables.offers.get(req.params.id);
 if(!offer || offer.provider_id!==req.user.id)return res.status(404).json({error:{code:"not_found",message:"Offer not found",request_id:req.id}});
 if(!["published","paused"].includes(offer.status))return res.status(409).json({error:{code:"moderated_offer",message:"A moderated offer cannot be republished by its provider",request_id:req.id}});
 if(typeof req.body.published!=="boolean")return res.status(422).json({error:{code:"validation_failed",message:"published must be a boolean",request_id:req.id}});
 if(req.body.published && offer.expires_at<=Date.now())return res.status(409).json({error:{code:"offer_expired",message:"Update the expiry before publishing this offer",request_id:req.id}});
 offer.status=req.body.published?"published":"paused";
 res.json({id:offer.id,status:offer.status});
});
router.get("/me/offers",auth,allow("provider"),(req,res)=>res.json({items:values("offers").filter(o=>o.provider_id===req.user.id && (!req.query.status||o.status===req.query.status)),next_cursor:null}));
router.get("/offer-options",(_req,res)=>res.json({categories:[{id:"meals",name:"Meals"},{id:"bakery",name:"Bakery"},{id:"produce",name:"Produce"}],dietary_tags:[{id:"vegetarian",name:"Vegetarian"}],catalogue_mode:"local_demo"}));
router.get("/me/favorites",auth,allow("customer","charity"),(req,res)=>res.json({items:[...tables.favorites.values()].filter(f=>f.user_id===req.user.id).map(f=>tables.offers.get(f.offer_id)).filter(Boolean),next_cursor:null}));
router.put("/me/favorites/:id",auth,allow("customer","charity"),(req,res)=>{if(!tables.offers.has(req.params.id))return res.status(404).json({error:{code:"not_found",message:"Offer not found",request_id:req.id}});const key=`${req.user.id}:${req.params.id}`;tables.favorites.set(key,{user_id:req.user.id,offer_id:req.params.id});res.status(204).end();});
router.delete("/me/favorites/:id",auth,allow("customer","charity"),(req,res)=>{tables.favorites.delete(`${req.user.id}:${req.params.id}`);res.status(204).end();});
module.exports=router;
