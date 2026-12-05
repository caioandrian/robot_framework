"""Sobe a demo (app/) em http://localhost:5173, roda a suíte Robot Framework teste_demo/
e gera app/report/results.json (exibido na aba "Robot" da página).

Uso: python run_demo.py [argumentos extras do robot, ex.: --include smoke]
Código de saída = número de testes que falharam (0 = tudo passou).
"""
import functools
import http.server
import subprocess
import sys
import threading

PORT = 5173
OUTPUT_DIR = 'results/demo'


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def serve():
    handler = functools.partial(QuietHandler, directory='app')
    server = http.server.ThreadingHTTPServer(('localhost', PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


if __name__ == '__main__':
    server = serve()
    try:
        rc = subprocess.call([sys.executable, '-m', 'robot', '--outputdir', OUTPUT_DIR,
                              '--name', 'Demo', *sys.argv[1:], 'teste_demo'])
    finally:
        server.shutdown()
    subprocess.check_call([sys.executable, 'tools/robot_to_report.py', f'{OUTPUT_DIR}/output.xml', 'app/report/results.json'])
    sys.exit(rc)
