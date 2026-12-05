// Aba "Robot": lê app/report/results.json (gerado por tools/robot_to_report.py a partir do output.xml).
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const STATUS = {
  passed: { icon: '✅', label: 'Passou' },
  failed: { icon: '❌', label: 'Falhou' },
  flaky: { icon: '⚠️', label: 'Instável (passou após nova tentativa)' },
  skipped: { icon: '⏭️', label: 'Não executado' },
};

const Report = {
  async load() {
    const el = $('report');
    el.innerHTML = '<p class="muted">Carregando relatório...</p>';
    try {
      // ?report=<cenario> usa um relatório mockado (app/api/mocks/report/<cenario>.json)
      const data = params.get('report')
        ? await Api.request('report')
        : await fetch('report/results.json', { cache: 'no-store' }).then((r) => { if (!r.ok) throw new Error(r.status); return r.json(); });
      el.innerHTML = this.template(data);
    } catch {
      el.innerHTML = `<div class="card" data-test="report-empty">
        <h4>Nenhum relatório encontrado</h4>
        <p class="muted">Rode <code>python run_demo.py</code> para gerar <code>app/report/results.json</code> e clique em "Recarregar".</p></div>`;
    }
  },

  template(r) {
    const t = r.totals;
    const ok = r.status === 'passed';
    const pct = (n) => (t.total ? (n / t.total) * 100 : 0);
    const groups = r.tests.reduce((acc, c) => ((acc[c.area] ||= []).push(c), acc), {});
    return `
      <div class="report-head ${ok ? 'ok' : 'ko'}">
        <div>
          <div class="muted">Resultado geral</div>
          <div class="report-status" data-test="report-status">${ok ? 'PASSOU' : 'FALHOU'}</div>
          <div class="muted">Executado em ${new Date(r.generatedAt).toLocaleString('pt-BR')} · duração ${(r.duration / 1000).toFixed(1)}s</div>
          ${r.tool === 'robot' ? '<div class="muted">Relatórios nativos do Robot: <a href="report/robot/log.html" target="_blank" rel="noopener" data-test="robot-log">log.html</a> · <a href="report/robot/report.html" target="_blank" rel="noopener" data-test="robot-report">report.html</a></div>' : ''}
        </div>
      </div>
      <div class="grid stats">
        <div class="card stat"><span>Total</span><strong data-test="report-total">${t.total}</strong></div>
        <div class="card stat pass"><span>Passaram</span><strong data-test="report-passed">${t.passed}</strong></div>
        <div class="card stat fail"><span>Falharam</span><strong data-test="report-failed">${t.failed}</strong></div>
        <div class="card stat"><span>Instáveis / ignorados</span><strong>${t.flaky + t.skipped}</strong></div>
      </div>
      <div class="bar" title="${t.passed} passaram, ${t.failed} falharam">
        <span class="pass" style="width:${pct(t.passed + t.flaky)}%"></span><span class="fail" style="width:${pct(t.failed)}%"></span>
      </div>
      ${Object.entries(groups).map(([area, cases]) => `
        <h3>${esc(area)} <span class="muted">(${cases.filter((c) => c.status !== 'failed').length}/${cases.length})</span></h3>
        ${cases.map((c) => this.caseTemplate(c)).join('')}`).join('')}`;
  },

  caseTemplate(c) {
    const s = STATUS[c.status] || STATUS.failed;
    return `
      <details class="case st-${c.status}" data-test="report-case">
        <summary><span>${s.icon} ${esc(c.title)}</span><span class="muted">${s.label} · ${(c.duration / 1000).toFixed(1)}s</span></summary>
        <dl>
          <dt>O que foi testado</dt><dd data-test="case-tested">${esc(c.tested)}</dd>
          <dt>Resultado esperado</dt><dd data-test="case-expected">${esc(c.expected)}</dd>
          <dt>Resultado obtido</dt><dd data-test="case-obtained" class="obtained">${esc(c.obtained)}</dd>
        </dl>
        <details class="tech"><summary>Detalhes técnicos</summary>
          <p class="muted">Arquivo: <code>${esc(c.file)}</code> · Grupo: ${esc(c.suite)} · Tentativas extras: ${c.retries}</p>
          ${c.technicalError ? `<pre>${esc(c.technicalError)}</pre>` : ''}
        </details>
      </details>`;
  },
};
