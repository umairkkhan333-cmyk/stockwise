const express = require('express');
const router = express.Router();

// Placeholder route — baad mein real code aayega
router.get('/', (req, res) => {
  res.json({ message: 'Auth routes working' });
});

module.exports = router;