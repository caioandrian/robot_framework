// "API" REST: os dados iniciais vêm de app/api/*.json via fetch.
//
// Mock de API (usado pelos testes Robot Framework): cada recurso pode ser trocado por um
// cenário da query string, ex.: ?products=caros&accounts=baixo-saldo&posts=500
// O cenário é um envelope em app/api/mocks/<recurso>/<cenario>.json no formato
//   { "status": 200, "delay": 0, "body": ... }
// e o "servidor mock" abaixo aplica o atraso e o status HTTP antes de entregar o body.
// Toda chamada fica registrada em window.__apiCalls para os testes validarem o tráfego.
const params = new URLSearchParams(location.search);
window.__apiCalls = [];

const MockServer = {
  async respond(resource, scenario) {
    const url = `api/mocks/${resource}/${scenario}.json`;
    const res = await fetch(url, { cache: 'no-store' });
    if (!res.ok) throw new Error(`Cenário de mock inexistente: ${url}`);
    const { status = 200, delay = 0, body = null } = await res.json();
    if (delay) await new Promise((r) => setTimeout(r, delay));
    return { url, status, ok: status >= 200 && status < 300, body };
  },
};

const Api = {
  async request(resource, override) {
    const started = performance.now();
    const scenario = override ?? params.get(resource);
    let call;
    if (scenario) {
      call = await MockServer.respond(resource, scenario);
    } else {
      const url = `api/${resource}.json`;
      const res = await fetch(url, { cache: 'no-store' });
      call = { url, status: res.status, ok: res.ok, body: res.ok ? await res.json() : null };
    }
    window.__apiCalls.push({ resource, url: call.url, status: call.status, mocked: Boolean(scenario), ms: Math.round(performance.now() - started) });
    if (!call.ok) throw new Error(`GET ${call.url} → HTTP ${call.status}`);
    return call.body;
  },

  get(resource) {
    return this.request(resource);
  },

  // Carrega o seed a partir da API. Retorna null se o estado já existe no localStorage.
  async bootstrap() {
    if (Store.has()) return null;
    const [products, accounts, posts] = await Promise.all([this.get('products'), this.get('accounts'), this.get('posts')]);
    if (!Array.isArray(products) || !Array.isArray(posts) || typeof accounts !== 'object') {
      throw new Error('Resposta da API em formato inesperado');
    }
    Store.init({ products, accounts, posts });
    return { products, accounts, posts };
  },
};

// "Tentar novamente" depois de um erro volta a usar a API real (o mock só vale para a 1ª carga).
window.__clearApiMocks = () => ['products', 'accounts', 'posts', 'report'].forEach((r) => params.delete(r));
