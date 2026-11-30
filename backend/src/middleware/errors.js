function notFound(req, res) {
  res.status(404).json({ error: { code: "not_found", message: "Route not found", request_id: req.id } });
}
function errorHandler(err, req, res, _next) {
  if (err.name === "ZodError") return res.status(422).json({error:{code:"validation_failed",message:"Check the form",fields:err.flatten().fieldErrors,request_id:req.id}});
  if (err.status >= 500 || !err.status) console.error(err);
  if (err.code === "LIMIT_FILE_SIZE") return res.status(413).json({ error: { code: "file_too_large", message: "File exceeds upload limit", request_id: req.id } });
  res.status(err.status || 500).json({ error: { code: err.code || "internal_error", message: err.expose ? err.message : "Internal server error", request_id: req.id } });
}
module.exports = { notFound, errorHandler };
