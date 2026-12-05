*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    Resiliência

*** Test Cases ***
Enfileira eventos offline e processa ao reconectar
    [Documentation]    Testado: ficar offline, adicionar item e voltar online | Esperado: banner offline, evento QUEUED e contador atualizado só ao reconectar
    Abrir demo
    Execute Javascript    window.__bus.setOffline(true)
    Deve estar visível    offline-banner
    Clicar    add-p1
    Wait Until Page Contains Element    css:[data-test="log-row"].st-QUEUED
    Texto deve ser    cart-count    0
    Execute Javascript    window.__bus.setOffline(false)
    Não deve estar visível    offline-banner
    Texto deve ser    cart-count    1

Reseta o ambiente para os dados da API
    [Documentation]    Testado: comprar um item e clicar em "Resetar ambiente" | Esperado: pedidos e log limpos, estoque volta ao valor da API
    Abrir demo
    Adicionar ao carrinho    p1    1
    Clicar    checkout-btn
    Texto deve ser    order-status    CONFIRMED
    FOR    ${evento}    IN    OrderConfirmed    EmailQueued    PaymentProcessed    StockReserved
        Evento deve estar no log    ${evento}
    END
    Clicar    reset-btn
    Deve conter    orders    Nenhum pedido
    Texto deve ser    stock-p1    Estoque: 10
    Page Should Not Contain Element    css:[data-test="log-row"]
