// "Banco de dados" mock: todo o estado vive no localStorage.
// Cada escrita dispara 'state-changed' para a UI reagir (evento de front-end).
const STATE_KEY = 'eda.state';
const LOG_KEY = 'eda.events';

// O seed vem da API (js/core/api.js); aqui fica só o estado que é local ao front-end.
let baseData = { products: [], accounts: { alice: 0, bob: 0 }, posts: [] };
let baseLoaded = false; // só persiste o estado depois que a API respondeu

const seed = (data = baseData) => ({
  // E-commerce
  products: structuredClone(data.products),
  cart: [],
  orders: {},
  emails: [],
  // Banco
  accounts: structuredClone(data.accounts),
  transfers: {},
  // Fórum (usuário logado = Ana)
  currentUser: 'Ana',
  posts: structuredClone(data.posts),
  notifications: 0,
  typing: null,
});

const Store = {
  has() {
    return localStorage.getItem(STATE_KEY) !== null;
  },
  init(data) {
    baseData = data;
    baseLoaded = true;
    localStorage.setItem(STATE_KEY, JSON.stringify(seed(data)));
  },
  get() {
    const raw = localStorage.getItem(STATE_KEY);
    if (!raw) {
      const s = seed();
      if (baseLoaded) localStorage.setItem(STATE_KEY, JSON.stringify(s));
      return s;
    }
    return JSON.parse(raw);
  },
  update(mutator) {
    const s = this.get();
    mutator(s);
    localStorage.setItem(STATE_KEY, JSON.stringify(s));
    window.dispatchEvent(new CustomEvent('state-changed'));
  },
  events() {
    return JSON.parse(localStorage.getItem(LOG_KEY) || '[]');
  },
  log(entry) {
    const list = this.events();
    list.push(entry);
    localStorage.setItem(LOG_KEY, JSON.stringify(list));
    window.dispatchEvent(new CustomEvent('state-changed'));
  },
  reset() {
    localStorage.removeItem(STATE_KEY);
    localStorage.removeItem(LOG_KEY);
    this.get();
  },
};
