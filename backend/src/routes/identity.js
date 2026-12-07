const router = require("express").Router();
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const { z } = require("zod");
const { tables, id } = require("../store");
const { auth, signAccess } = require("../middleware/auth");
const tokenKey = token => require("node:crypto").createHash("sha256").update(String(token)).digest("hex");
const REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || "dev_refresh_secret_change_me";
const common = z.object({
  full_name: z.string().min(2), email: z.string().trim().toLowerCase().email(), phone: z.string().min(7),
  password: z.string().min(8), role: z.enum(["customer","provider","charity"]),
  accepted_terms_version: z.string().min(1), city_id: z.string().optional(), profile: z.record(z.string(), z.any()).optional()
});
function publicUser(u) { const { password_hash, ...safe } = u; return safe; }
function session(user) {
  const access_token = signAccess(user);
  const refresh_token = jwt.sign({ sub: user.id, nonce: id("rt") }, REFRESH_SECRET, { expiresIn: process.env.REFRESH_TOKEN_TTL || "7d" });
  tables.refreshTokens.set(tokenKey(refresh_token), user.id);
  return { access_token, refresh_token, token_type: "Bearer", expires_in: jwt.decode(access_token).exp - jwt.decode(access_token).iat, user: publicUser(user) };
}
router.get("/registration/options", (_req,res) => res.json({
  cities: [{id:"cairo",name:"Cairo"},{id:"giza",name:"Giza"},{id:"alexandria",name:"Alexandria"}], business_types: [{id:"restaurant",name:"Restaurant"},{id:"bakery",name:"Bakery"}], organization_types: [{id:"charity",name:"Charity"}], beneficiary_groups: [{id:"families",name:"Families"}],
  terms_version: "v1", terms_url: null, privacy_url: null, catalogue_mode: "local_demo"
}));
router.post("/auth/register", async (req,res,next) => {
  try {
    const data = common.parse(req.body);
    if ([...tables.users.values()].some(u => u.email === data.email || u.phone === data.phone))
      return res.status(409).json({ error: { code: "email_or_phone_in_use", message: "Email or phone already registered", request_id: req.id } });
    if (data.role === "customer" && !data.city_id) return res.status(422).json({ error: { code:"validation_failed", message:"city_id is required", fields:{city_id:["required"]}, request_id:req.id } });
    if (["provider","charity"].includes(data.role) && !data.profile) return res.status(422).json({ error:{code:"validation_failed",message:"profile is required",fields:{profile:["required"]},request_id:req.id} });
    const user = { id:id("usr"), full_name:data.full_name, email:data.email.toLowerCase(), phone:data.phone,
      password_hash:await bcrypt.hash(data.password,12), role:data.role,
      status:["provider","charity"].includes(data.role) ? "pending_review" : "active",
      city_id:data.city_id || data.profile?.city_id, profile:data.profile || {}, created_at:new Date().toISOString() };
    if ([...tables.users.values()].some(u => u.email === user.email || u.phone === user.phone)) return res.status(409).json({error:{code:"email_or_phone_in_use",message:"Email or phone already registered",request_id:req.id}});
    tables.users.set(user.id,user);
    res.status(201).json({ user_id:user.id, role:user.role, status:user.status, next_action:user.status === "active" ? "sign_in" : "await_review" });
  } catch(e) { if(e.name==="ZodError") return res.status(422).json({error:{code:"validation_failed",message:"Check the form",fields:e.flatten().fieldErrors,request_id:req.id}}); next(e); }
});
router.post("/auth/login", async (req,res,next) => {
  try {
  const credentials = z.object({email:z.string().email(),password:z.string().min(1)}).parse(req.body);
  const user=[...tables.users.values()].find(u=>u.email===credentials.email.toLowerCase());
  if(!user || !(await bcrypt.compare(credentials.password,user.password_hash))) return res.status(401).json({error:{code:"invalid_credentials",message:"Invalid credentials",request_id:req.id}});
  if(["suspended","rejected"].includes(user.status)) return res.status(403).json({error:{code:"account_suspended",message:"Account suspended",request_id:req.id}});
  res.json(session(user));
  } catch (error) { next(error); }
});
router.post("/auth/refresh",(req,res)=>{
  const token=req.body.refresh_token, userId=tables.refreshTokens.get(tokenKey(token));
  if(!token || !userId) return res.status(401).json({error:{code:"invalid_refresh_token",message:"Invalid or reused refresh token",request_id:req.id}});
  try { jwt.verify(token,REFRESH_SECRET); } catch { tables.refreshTokens.delete(tokenKey(token)); return res.status(401).json({error:{code:"invalid_refresh_token",message:"Expired refresh token",request_id:req.id}}); }
  tables.refreshTokens.delete(tokenKey(token));
  const user = tables.users.get(userId);
  if (!user || ["suspended","rejected"].includes(user.status)) return res.status(401).json({error:{code:"invalid_session",message:"Account unavailable",request_id:req.id}});
  res.json(session(user));
});
router.post("/auth/logout",(req,res)=>{ if(req.body.refresh_token) tables.refreshTokens.delete(tokenKey(req.body.refresh_token)); res.status(204).end(); });
router.get("/me",auth,(req,res)=>res.json(publicUser(req.user)));
router.patch("/me",auth,(req,res)=>{
  const parsed = z.object({full_name:z.string().trim().min(2),city_id:z.string().min(1),address:z.string().max(1000),description:z.string().max(2000)}).partial().strict().safeParse(req.body);
  if (!parsed.success) return res.status(422).json({error:{code:"validation_failed",message:"Invalid profile fields",request_id:req.id}});
  Object.assign(req.user, parsed.data);
  if(req.user.profile && req.user.role!=="customer") {for(const key of ["address","description","city_id"])if(parsed.data[key]!==undefined)req.user.profile[key]=parsed.data[key];}
  res.json(publicUser(req.user));
});
router.post("/me/password",auth,require("express-rate-limit")({windowMs:15*60*1000,limit:10}),async(req,res,next)=>{
 try {
  const parsed=z.object({current_password:z.string().min(1),new_password:z.string().min(10).max(72)}).safeParse(req.body);
  if(!parsed.success || Buffer.byteLength(parsed.data.new_password,"utf8")>72)return res.status(422).json({error:{code:"validation_failed",message:"New password must contain at least 10 characters and at most 72 UTF-8 bytes"}});
  if(!await bcrypt.compare(parsed.data.current_password,req.user.password_hash))return res.status(403).json({error:{code:"invalid_credentials",message:"Current password is incorrect"}});
  req.user.password_hash=await bcrypt.hash(parsed.data.new_password,12);
  req.user.token_version=(req.user.token_version||0)+1;
  for(const [key,userId] of tables.refreshTokens)if(userId===req.user.id)tables.refreshTokens.delete(key);
  res.status(204).end();
 }catch(error){next(error);}
});
router.post("/auth/social",(_req,res)=>res.status(501).json({error:{code:"integration_required",message:"Configure Google/Apple issuer, audience, signature and nonce verification before enabling social sign-in."}}));
router.post(["/auth/recovery/challenges", "/auth/recovery/challenges/:id/resend", "/auth/recovery/challenges/:id/verify", "/auth/recovery/reset"], (_req,res) => res.status(501).json({error:{code:"recovery_not_configured",message:"Email/SMS recovery is not configured locally."}}));
module.exports=router;
