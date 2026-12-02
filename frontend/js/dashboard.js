// =============================
// DASHBOARD
// =============================

async function loadDashboard() {
  try {
    const summary = await api.getSummary();

    document.getElementById('stat-products').textContent   = summary.total_products   || 0;
    document.getElementById('stat-today-sales').textContent = 'Rs ' + Number(summary.today_sales || 0).toFixed(2);
    document.getElementById('stat-invoices').textContent   = summary.today_invoices   || 0;
    document.getElementById('stat-low-stock').textContent  = summary.low_stock_count  || 0;

    loadLowStock();
    loadWeeklyChart();
  } catch (err) {
    console.error('Dashboard error:', err.message);
  }
}

async function loadLowStock() {
  const tbody = document.getElementById('low-stock-table');
  try {
    const rows = await api.getLowStock();
    if (rows.length === 0) {
      tbody.innerHTML = '<tr><td colspan="5" class="text-center text-muted">No low stock items 🎉</td></tr>';
      return;
    }
    tbody.innerHTML = rows.map(r => `
      <tr>
        <td><strong>${r.name}</strong></td>
        <td>${r.sku || '—'}</td>
        <td>${r.current_stock}</td>
        <td>${r.reorder_level}</td>
        <td><span class="badge badge-danger">Low</span></td>
      </tr>
    `).join('');
  } catch (err) {
    tbody.innerHTML = `<tr><td colspan="5" class="text-center text-muted">Error: ${err.message}</td></tr>`;
  }
}

async function loadWeeklyChart() {
  const canvas = document.getElementById('weekly-chart');
  if (!canvas) return;
  try {
    const data = await api.getWeeklyReport();
    const labels = data.map(d => new Date(d.day).toLocaleDateString('en-PK', { weekday: 'short' }));
    const totals = data.map(d => Number(d.total));

    new Chart(canvas, {
      type: 'bar',
      data: {
        labels,
        datasets: [{
          label: 'Sales (Rs)',
          data: totals,
          backgroundColor: 'rgba(79, 70, 229, 0.7)',
          borderRadius: 8
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { display: false } },
        scales: {
          y: { beginAtZero: true, grid: { color: '#f3f4f6' } },
          x: { grid: { display: false } }
        }
      }
    });
  } catch (err) {
    console.error('Chart error:', err.message);
  }
}

window.loadDashboard = loadDashboard;
window.loadLowStock = loadLowStock;