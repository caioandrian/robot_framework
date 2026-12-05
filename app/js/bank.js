// Banco: transferência como saga de eventos.
// TransferRequested -> BalanceDebited -> BalanceCredited -> TransferCompleted
// Idempotência de negócio por transferId; eventos fora de ordem são rejeitados.
const Bank = {
  transfer(from, to, amount, transferId = uid('tx')) {
    Bus.publish('TransferRequested', { transferId, from, to, amount }, { correlationId: transferId });
  },

  render(s) {
    $('bal-alice').textContent = `R$ ${s.accounts.alice}`;
    $('bal-bob').textContent = `R$ ${s.accounts.bob}`;
    section('transfers', s.transfers, $('transfers'), (txs) =>
      Object.values(txs).map((t) => `
        <li data-test="transfer" data-transfer-id="${t.transferId}">
          <code>${t.transferId}</code> ${t.from} → ${t.to}: R$ ${t.amount} —
          <strong data-test="transfer-status">${t.status}</strong>${t.reason ? ` <span class="muted">(${t.reason})</span>` : ''}
        </li>`).join('') || '<li class="muted">Nenhuma transferência</li>');
  },
};

Bus.subscribe('TransferRequested', (e) => {
  const { transferId, from, to, amount } = e.payload;
  let outcome;
  let reason;
  Store.update((s) => {
    if (s.transfers[transferId]) { outcome = 'duplicate'; return; }
    const tx = { transferId, from, to, amount, status: 'PENDING' };
    s.transfers[transferId] = tx;
    if (!(amount > 0) || from === to) reason = 'Dados inválidos';
    else if (s.accounts[from] < amount) reason = 'Saldo insuficiente';
    if (reason) { tx.status = 'FAILED'; tx.reason = reason; outcome = 'failed'; return; }
    s.accounts[from] -= amount;
    tx.status = 'DEBITED';
    outcome = 'debited';
  });
  if (outcome === 'duplicate') emit(e, 'TransferIgnored', { transferId, reason: 'já processada (idempotência)' });
  if (outcome === 'failed') emit(e, 'TransferFailed', { transferId, reason });
  if (outcome === 'debited') emit(e, 'BalanceDebited', { transferId, to, amount });
});

Bus.subscribe('BalanceDebited', (e) => {
  const { transferId } = e.payload;
  let ok = false;
  Store.update((s) => {
    const tx = s.transfers[transferId];
    if (!tx || tx.status !== 'DEBITED') return; // fora de ordem / desconhecido
    s.accounts[tx.to] += tx.amount;
    tx.status = 'COMPLETED';
    ok = true;
  });
  if (!ok) return emit(e, 'EventRejected', { transferId, reason: 'evento fora de ordem ou transferência desconhecida' });
  emit(e, 'BalanceCredited', { transferId });
  emit(e, 'TransferCompleted', { transferId });
});
