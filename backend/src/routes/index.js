const router = require("express").Router();
router.use(require("./identity"));
router.use(require("./offers"));
router.use(require("./orders"));
router.use(require("./operations"));
module.exports = router;
