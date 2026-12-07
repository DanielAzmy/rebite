const router=require("express").Router();
const {tables,id,values}=require("../store");
const {auth,allow}=require("../middleware/auth");
function fail(res,status,code,message,req){return res.status(status).json({error:{code,message,request_id:req.id}});}
function notify(userId,title,orderId) {
 const notification=id("ntf");tables.notifications.set(notification,{id:notification,user_id:userId,title,order_id:orderId,read:false,created_at:new Date().toISOString()});
}
router.post("/orders",auth,allow("customer","charity"),(req,res)=>{
 const key=req.headers["idempotency-key"];if(!key)return fail(res,400,"idempotency_key_required","Idempotency-Key is required",req);
 const actorKey=`${req.user.id}:${key}`, bodyHash=JSON.stringify(req.body);
 const previous=tables.idempotency.get(actorKey);if(previous){if(previous.body!==bodyHash)return fail(res,409,"idempotency_conflict","Key reused with different payload",req);return res.status(201).json(previous.response);}
 const offer=tables.offers.get(req.body.offer_id);if(!offer||offer.status!=="published"||offer.expires_at<=Date.now())return fail(res,409,"offer_expired","Offer is unavailable",req);
 const provider=tables.users.get(offer.provider_id);
 if(!provider || provider.status!=="active")return fail(res,409,"offer_unavailable","Provider is not available",req);
 const q=Number(req.body.quantity);if(!Number.isInteger(q)||q<1)return fail(res,422,"validation_failed","quantity must be a positive integer",req);
 if(!offer.fulfillment.includes(req.body.fulfillment))return fail(res,422,"invalid_fulfillment","Choose a fulfillment supported by the offer",req);
 if(req.body.payment_method==="online")return fail(res,501,"gateway_not_configured","Online payments are not configured; use cash",req);
 if(offer.available_portions<q)return fail(res,409,"insufficient_stock","Not enough portions",req);
 if(req.body.fulfillment==="delivery"&&(typeof req.body.delivery_address!=="string" || req.body.delivery_address.trim().length<5 || req.body.delivery_address.length>1000))return fail(res,422,"validation_failed","delivery_address is required",req);
 if(offer.type==="donation"&&req.body.payment_method!=="none")return fail(res,422,"invalid_payment_method","Donation payment_method must be none",req);
 if(offer.type==="discounted"&&!["cash","online"].includes(req.body.payment_method))return fail(res,422,"invalid_payment_method","Purchase payment method must be cash or online",req);
 offer.available_portions-=q;
 const total=offer.unit_price_minor*q;
 const order={id:id("ord"),offer_id:offer.id,customer_id:req.user.id,provider_id:offer.provider_id,quantity:q,fulfillment:req.body.fulfillment,delivery_address:req.body.fulfillment==="delivery"?req.body.delivery_address.trim():null,payment_method:req.body.payment_method,status:"requested",subtotal_minor:total,delivery_fee_minor:0,total_minor:total,currency:offer.currency,payment_status:req.body.payment_method==="none"?"not_required":"unpaid",history:[{status:"requested",at:new Date().toISOString()}]};
 tables.orders.set(order.id,order);notify(order.provider_id,"طلب جديد بانتظار الموافقة",order.id);const response={id:order.id,offer_id:order.offer_id,quantity:q,status:order.status,subtotal_minor:total,delivery_fee_minor:0,total_minor:total,currency:order.currency,payment_status:order.payment_status};
 tables.idempotency.set(actorKey,{body:bodyHash,response});res.status(201).json(response);
});
router.get("/orders",auth,(req,res)=>{const list=values("orders").filter(o=>req.user.role==="admin"||o.customer_id===req.user.id||o.provider_id===req.user.id).filter(o=>!req.query.status||o.status===req.query.status);res.json({items:list.map(o=>({...o,offer_title:tables.offers.get(o.offer_id)?.title,...(req.user.id===o.provider_id||req.user.role==="admin"?{customer_name:tables.users.get(o.customer_id)?.full_name,customer_phone:tables.users.get(o.customer_id)?.phone}:{})})),next_cursor:null});});
router.get("/orders/:id",auth,(req,res)=>{const o=tables.orders.get(req.params.id);if(!o||!(req.user.role==="admin"||o.customer_id===req.user.id||o.provider_id===req.user.id))return fail(res,404,"not_found","Order not found",req);res.json(o);});
router.post("/orders/:id/transitions",auth,(req,res)=>{
 const o=tables.orders.get(req.params.id);if(!o)return fail(res,404,"not_found","Order not found",req);
 if(req.user.status!=="active")return fail(res,403,"forbidden","Account is not active",req);
 const action=req.body.action, expected=req.body.expected_status;
 if(action==="dispatch"&&o.fulfillment!=="delivery")return fail(res,409,"invalid_transition","Pickup orders cannot be dispatched",req);
 if(expected&&o.status!==expected)return fail(res,409,"invalid_transition","Order status changed",req);
 if(action==="complete"&&o.fulfillment==="delivery"&&o.status!=="out_for_delivery")return fail(res,409,"invalid_transition","Dispatch delivery before completion",req);
 const providerActions=["accept","reject","mark_ready","dispatch","complete"];
 if(providerActions.includes(action)&&o.provider_id!==req.user.id)return fail(res,403,"forbidden","Only listing provider can perform this action",req);
 if(action==="cancel"&&o.customer_id!==req.user.id)return fail(res,403,"forbidden","Only requester can cancel",req);
 const transitions={requested:{accept:"accepted",reject:"rejected",cancel:"cancelled"},accepted:{mark_ready:"ready",cancel:"cancelled"},ready:{dispatch:"out_for_delivery",complete:"completed"},out_for_delivery:{complete:"completed"}};
 const next=transitions[o.status]?.[action];if(!next)return fail(res,409,"invalid_transition","Action is not valid for current status",req);
 if(next==="completed"&&o.payment_method==="cash")o.payment_status="paid";
 notify(o.customer_id,{accepted:"تم قبول طلبك",rejected:"تم رفض طلبك",ready:"طلبك جاهز",out_for_delivery:"طلبك في الطريق",completed:"تم تسليم طلبك",cancelled:"تم إلغاء طلبك"}[next],o.id);
 if(next==="cancelled")notify(o.provider_id,"ألغى العميل الطلب",o.id);
 o.status=next;o.history.push({status:next,at:new Date().toISOString()});
 if(["rejected","cancelled"].includes(next)){const offer=tables.offers.get(o.offer_id);if(offer)offer.available_portions+=o.quantity;}
 res.json({id:o.id,status:o.status,at:new Date().toISOString()});
});
router.post("/orders/:id/payments",auth,(req,res)=>{
 const o=tables.orders.get(req.params.id);if(!o||o.customer_id!==req.user.id)return fail(res,404,"not_found","Order not found",req);
 if(!req.headers["idempotency-key"])return fail(res,400,"idempotency_key_required","Idempotency-Key is required",req);
 if(o.payment_method!=="online"||o.total_minor===0)return fail(res,409,"checkout_not_required","This order does not require online checkout",req);
 return fail(res,501,"gateway_not_configured","Online checkout is not configured",req);
});
router.get("/payments/:id",auth,(req,res)=>{const p=tables.payments.get(req.params.id);if(!p)return fail(res,404,"not_found","Payment not found",req);const o=tables.orders.get(p.order_id);if(o.customer_id!==req.user.id)return fail(res,404,"not_found","Payment not found",req);res.json({...p,can_retry:p.status==="failed"});});
router.post("/payments/webhooks/:gateway",(_req,res)=>res.status(501).json({error:{code:"gateway_not_configured",message:"Configure gateway signature verification and event reconciliation before accepting webhooks."}}));
router.get("/payment-methods",auth,(req,res)=>res.json({methods:[{id:"cash",enabled:true},{id:"online",enabled:false}]}));
module.exports=router;
