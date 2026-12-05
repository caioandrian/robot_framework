// E-commerce: carrinho + checkout coreografado por eventos.
// OrderCreated é consumido em paralelo por Pagamento, Estoque, Notificação e Antifraude.
const Shop = {
  total(items, products) {
    return items.reduce((t, i) => t + products.find((p) => p.id === i.id).price * i.qty, 0);
  },

  addToCart(productId) {
    Bus.publish('AddToCartRequested', { productId });
  },

  checkout() {
    const s = Store.get();
    if (!s.cart.length) return; // guarda contra clique duplo: carrinho já foi esvaziado
    const orderId = uid('order');
    const items = s.cart;
    const total = this.total(items, s.products);
    Store.update((st) => {
      st.orders[orderId] = { id: orderId, items, total, status: 'PENDING', steps: {} };
      st.cart = [];
    });
    Bus.publish('OrderCreated', { orderId, items, total }, { correlationId: orderId });
  },

  render(s) {
    $('cart-count').textContent = s.cart.reduce((n, i) => n + i.qty, 0);
    $('checkout-btn').disabled = !s.cart.length;
    section('products', s.products, $('products'), (ps) =>
      ps.length ? ps.map((p) => `
        <div class="card" data-test="product-${p.id}">
          <h4 data-test="name-${p.id}">${p.name}</h4><p data-test="price-${p.id}">R$ ${p.price}</p>
          <p data-test="stock-${p.id}">Estoque: ${p.stock}</p>
          <button data-action="add" data-id="${p.id}" data-test="add-${p.id}">Adicionar</button>
        </div>`).join('') : '<p class="muted" data-test="products-empty">Nenhum produto disponível</p>');
    section('cart', { cart: s.cart, products: s.products }, $('cart'), ({ cart, products }) =>
      cart.length
        ? cart.map((i) => `<li data-test="cart-item-${i.id}">${products.find((p) => p.id === i.id).name} × ${i.qty}</li>`).join('')
        : '<li class="muted" data-test="cart-empty">Carrinho vazio</li>');
    section('orders', s.orders, $('orders'), (orders) =>
      Object.values(orders).map((o) => `
        <li data-test="order" data-order-id="${o.id}">
          <code>${o.id}</code> — R$ ${o.total} —
          <strong data-test="order-status">${o.status}</strong>${o.reason ? ` <span class="muted">(${o.reason})</span>` : ''}
        </li>`).join('') || '<li class="muted">Nenhum pedido</li>');
  },
};

// ---- "Backend" mock (consumidores de eventos) ----
Bus.subscribe('AddToCartRequested', (e) => {
  let count = 0;
  Store.update((s) => {
    const item = s.cart.find((i) => i.id === e.payload.productId);
    item ? item.qty++ : s.cart.push({ id: e.payload.productId, qty: 1 });
    count = s.cart.reduce((n, i) => n + i.qty, 0);
  });
  emit(e, 'CartUpdated', { count });
});

// Serviço de Pagamento (+ antifraude simplificado: acima de R$ 1000 é recusado)
Bus.subscribe('OrderCreated', (e) => {
  const ok = e.payload.total <= 1000;
  emit(e, ok ? 'PaymentProcessed' : 'PaymentDeclined', { orderId: e.payload.orderId });
});

// Serviço de Estoque (tudo-ou-nada)
Bus.subscribe('OrderCreated', (e) => {
  let ok = false;
  Store.update((s) => {
    ok = e.payload.items.every((i) => s.products.find((p) => p.id === i.id).stock >= i.qty);
    if (ok) e.payload.items.forEach((i) => (s.products.find((p) => p.id === i.id).stock -= i.qty));
  });
  emit(e, ok ? 'StockReserved' : 'StockUnavailable', { orderId: e.payload.orderId });
});

// Serviço de Notificação
Bus.subscribe('OrderCreated', (e) => {
  Store.update((s) => s.emails.push({ orderId: e.payload.orderId, to: 'cliente@demo.local' }));
  emit(e, 'EmailQueued', { orderId: e.payload.orderId });
});

// Orquestrador do pedido: junta os resultados (que podem chegar em qualquer ordem)
function settleOrder(e, { step, reject }) {
  const orderId = e.payload.orderId;
  const release = (s, o) => {
    o.items.forEach((i) => (s.products.find((p) => p.id === i.id).stock += i.qty));
    o.released = true;
  };
  let result = null;
  Store.update((s) => {
    const o = s.orders[orderId];
    if (!o) return;
    if (step) o.steps[step] = true;
    // estoque reservado chegou DEPOIS da rejeição -> compensação
    if (o.status === 'REJECTED' && step === 'stock' && !o.released) { release(s, o); result = 'released'; return; }
    if (o.status !== 'PENDING') return;
    if (reject) {
      o.status = 'REJECTED';
      o.reason = reject;
      result = 'rejected';
      if (o.steps.stock && !o.released) { release(s, o); result = 'rejected+released'; }
      return;
    }
    if (o.steps.payment && o.steps.stock) { o.status = 'CONFIRMED'; result = 'confirmed'; }
  });
  if (result === 'confirmed') emit(e, 'OrderConfirmed', { orderId });
  if (result && result.startsWith('rejected')) emit(e, 'OrderRejected', { orderId, reason: reject });
  if (result && result.includes('released')) emit(e, 'StockReleased', { orderId });
}

Bus.subscribe('PaymentProcessed', (e) => settleOrder(e, { step: 'payment' }));
Bus.subscribe('StockReserved', (e) => settleOrder(e, { step: 'stock' }));
Bus.subscribe('PaymentDeclined', (e) => settleOrder(e, { reject: 'Pagamento recusado' }));
Bus.subscribe('StockUnavailable', (e) => settleOrder(e, { reject: 'Estoque indisponível' }));
