// Event bus mock: simula um broker (Kafka/RabbitMQ) dentro do navegador.
// - entrega ASSÍNCRONA com latência aleatória (eventos podem chegar fora de ordem)
// - dedupe por eventId (idempotência no nível do broker)
// - correlationId / causationId para rastreabilidade
// - modo offline: eventos ficam em fila e são reprocessados ao reconectar
const uid = (prefix) => `${prefix}-${Math.random().toString(36).slice(2, 10)}`;

const Bus = {
  handlers: {},
  processed: new Set(),
  queue: [],
  offline: !navigator.onLine,
  latency: [30, 250],

  subscribe(type, fn) {
    (this.handlers[type] ||= []).push(fn);
  },

  publish(type, payload = {}, meta = {}) {
    const evt = {
      eventId: meta.eventId || uid('evt'),
      type,
      payload,
      correlationId: meta.correlationId || uid('corr'),
      causationId: meta.causationId || null,
      ts: Date.now(),
    };
    if (this.offline) {
      this.queue.push(evt);
      Store.log({ ...evt, status: 'QUEUED' });
      return evt;
    }
    this.schedule(evt);
    return evt;
  },

  schedule(evt) {
    const [min, max] = this.latency;
    setTimeout(() => this.deliver(evt), min + Math.random() * (max - min));
  },

  deliver(evt) {
    if (this.processed.has(evt.eventId)) {
      Store.log({ ...evt, status: 'DUPLICATE_IGNORED' });
      return;
    }
    this.processed.add(evt.eventId);
    Store.log({ ...evt, status: 'DELIVERED' });
    for (const handler of this.handlers[evt.type] || []) {
      try {
        handler(evt);
      } catch (err) {
        Store.log({ ...evt, status: 'HANDLER_ERROR', error: err.message });
      }
    }
  },

  setOffline(value) {
    this.offline = value;
    window.dispatchEvent(new CustomEvent('state-changed'));
    if (!value) this.queue.splice(0).forEach((evt) => this.schedule(evt));
  },

  reset() {
    this.processed.clear();
    this.queue = [];
  },
};

// Emite um evento "filho", herdando o correlationId do evento que o causou.
const emit = (parent, type, payload) =>
  Bus.publish(type, payload, { correlationId: parent.correlationId, causationId: parent.eventId });

window.addEventListener('offline', () => Bus.setOffline(true));
window.addEventListener('online', () => Bus.setOffline(false));
