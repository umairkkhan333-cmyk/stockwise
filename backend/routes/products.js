const express = require('express');
const router = express.Router();

router.get('/', (req, res) => {
  res.json({ message: 'Products routes working' });
});

module.exports = router;