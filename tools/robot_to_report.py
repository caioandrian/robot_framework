"""Converte o output.xml do Robot Framework em app/report/results.json,
o mesmo formato exibido pela aba "Robot" da demo (app/js/report.js).

Uso: python tools/robot_to_report.py results/demo/output.xml app/report/results.json
"""
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

from robot.api import ExecutionResult, ResultVisitor


def readable_error(msg: str) -> str:
    """Traduz a mensagem técnica do Robot/Selenium em uma frase legível."""
    if not msg:
        return 'O teste foi interrompido sem detalhes de erro.'
    m = re.search(r"should have been '(.*?)' but it was '(.*?)'", msg, re.S)
    if m:
        return f'Esperava-se "{m.group(1)}", mas o sistema apresentou "{m.group(2)}".'
    m = re.search(r"(.+?) != (.+)", msg)
    if m and len(msg) < 200:
        return f'Esperava-se {m.group(2).strip()}, mas o sistema apresentou {m.group(1).strip()}.'
    if re.search(r'not (visible|found)|did not appear|not contain|did not match any elements', msg, re.I):
        return 'O elemento ou texto esperado não apareceu na tela dentro do tempo limite.'
    if re.search(r'timeout|timed out|failed after retrying', msg, re.I):
        return 'O sistema não reagiu dentro do tempo limite (o evento ou a mudança na tela não aconteceu).'
    return msg.splitlines()[0]


def parse_doc(doc: str) -> tuple[str, str]:
    """[Documentation] no formato 'Testado: ... | Esperado: ...'."""
    tested = re.search(r'Testado:\s*(.*?)(?:\s*\|\s*Esperado:|$)', doc, re.S)
    expected = re.search(r'Esperado:\s*(.*)$', doc, re.S)
    return (tested.group(1).strip() if tested else '—', expected.group(1).strip() if expected else '—')


class Collector(ResultVisitor):
    def __init__(self):
        self.tests = []

    def visit_test(self, test):
        suite = test.parent
        area = suite.metadata.get('Área') or suite.name
        tested, expected = parse_doc(test.doc or '')
        status = {'PASS': 'passed', 'FAIL': 'failed'}.get(test.status, 'skipped')
        seconds = test.elapsed_time.total_seconds()
        self.tests.append({
            'area': area,
            'file': Path(suite.source).as_posix().split('/robot_framework/')[-1] if suite.source else suite.name,
            'suite': suite.name,
            'title': test.name,
            'status': status,
            'duration': round(seconds * 1000),
            'retries': 0,
            'tested': tested,
            'expected': expected,
            'obtained': (f'Comportamento conforme o esperado ({seconds:.1f}s).' if status == 'passed'
                         else 'Teste não executado.' if status == 'skipped'
                         else readable_error(test.message)),
            'technicalError': test.message[:2000] if status == 'failed' else None,
        })


def main(output_xml: str, target: str) -> None:
    result = ExecutionResult(output_xml)
    collector = Collector()
    result.visit(collector)
    tests = collector.tests
    count = lambda s: sum(t['status'] == s for t in tests)
    report = {
        'tool': 'robot',
        'generatedAt': datetime.now(timezone.utc).isoformat(),
        'status': 'passed' if count('failed') == 0 else 'failed',
        'duration': round(result.suite.elapsed_time.total_seconds() * 1000),
        'totals': {'total': len(tests), 'passed': count('passed'), 'failed': count('failed'),
                   'skipped': count('skipped'), 'flaky': 0},
        'tests': tests,
    }
    Path(target).parent.mkdir(parents=True, exist_ok=True)
    Path(target).write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    print(f"[demo-report] {target} atualizado ({report['totals']['passed']}/{report['totals']['total']} passaram)")


if __name__ == '__main__':
    main(*sys.argv[1:3])
