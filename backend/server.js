const express = require('express');
const cors = require('cors');
require('dotenv').config();


require('./config/db');   // ← YE LINE ADD KARO


const app = express();

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({extended: true }));

app.use('/api/auth',       require('./routes/auth'));
app.use('/api/products',   require('./routes/products'));
app.use('/api/sales',      require('./routes/sales'));
app.use('/api/purchases',  require('./routes/purchases'));
app.use('/api/customers',  require('./routes/customers'));
app.use('/api/reports',    require('./routes/reports'));

app.get('/', (req, res) => {
  res.json({ status: 'OK', message: 'StockWise API is running' });
});

app.use((req,res) =>{
  res.status(404).json({ Error: 'Route Not Found'})
});

app.use((err,req,res,next) =>{
  console.error(err.stack)
  res.status(500).json({error:err.message});
});
const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
  console.log(`🚀 Server running on http://localhost:${PORT}`);
});