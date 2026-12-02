// =============================
// API HELPER — All backend calls
// =============================

const API_BASE = 'http://localhost:5000/api';

async function request(path, options = {}) {
  const token = localStorage.getItem('token');
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers['Authorization'] = `Bearer ${token}`;

  const res = await fetch(`${API_BASE}${path}`, { headers, ...options });
  const data = await res.json().catch(() => ({}));

  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

const api = {
  // Auth
  login: (data) => request('/auth/login', {
    method: 'POST',
    body: JSON.stringify(data)
  }),

  // Products
  getProducts:   ()      => request('/products'),
  getLowStock:   ()      => request('/products/low-stock'),
  getProduct:    (id)    => request(`/products/${id}`),
  addProduct:    (data)  => request('/products',       { method: 'POST',   body: JSON.stringify(data) }),
  updateProduct: (id, d) => request(`/products/${id}`, { method: 'PUT',    body: JSON.stringify(d) }),
  deleteProduct: (id)    => request(`/products/${id}`, { method: 'DELETE' }),

  // Sales
  getSales:      ()      => request('/sales'),
  getTodaySales: ()      => request('/sales/today'),
  saveSale:      (data)  => request('/sales', { method: 'POST', body: JSON.stringify(data) }),

  // Purchases
  getPurchases:  ()      => request('/purchases'),
  savePurchase:  (data)  => request('/purchases', { method: 'POST', body: JSON.stringify(data) }),

  // Customers
  getCustomers:  ()      => request('/customers'),
  addCustomer:   (data)  => request('/customers', { method: 'POST', body: JSON.stringify(data) }),

  // Reports
  getWeeklyReport: ()    => request('/reports/weekly'),
  getSummary:      ()    => request('/reports/summary')
};

window.api = api;