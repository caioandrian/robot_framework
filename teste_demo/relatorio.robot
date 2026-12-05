*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    Relatório

*** Test Cases ***
Renderiza totais e casos do relatório
    [Documentation]    Testado: abrir a aba Robot com relatório mockado (?report=exemplo: 1 passou, 1 falhou) | Esperado: status FALHOU, totais corretos, 2 casos e log de eventos oculto
    Abrir demo    ?report=exemplo
    Abrir aba    robot
    Texto deve ser    report-status    FALHOU
    Texto deve ser    report-total    2
    Texto deve ser    report-passed    1
    Texto deve ser    report-failed    1
    Quantidade deve ser    [data-test="report-case"]    2
    Não deve estar visível    event-log-panel

Mostra aviso quando não há relatório
    [Documentation]    Testado: relatório inexistente (?report=404) | Esperado: aviso "Nenhum relatório encontrado" e botão Recarregar disponível
    Abrir demo    ?report=404
    Abrir aba    robot
    Deve estar visível    report-empty
    Deve estar visível    reload-report
