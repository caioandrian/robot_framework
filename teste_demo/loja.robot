*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    Loja

*** Test Cases ***
Adiciona produtos ao carrinho e atualiza o contador
    [Documentation]    Testado: adicionar duas camisetas e um boné ao carrinho | Esperado: contador = 3 e itens listados no carrinho
    Abrir demo
    Deve estar visível    cart-empty
    Adicionar ao carrinho    p1    1
    Adicionar ao carrinho    p1    2
    Adicionar ao carrinho    p3    3
    Deve conter    cart-item-p1    Camiseta × 2
    Deve conter    cart-item-p3    Boné × 1

Confirma o pedido e baixa o estoque
    [Documentation]    Testado: finalizar compra de 2 camisetas com estoque disponível | Esperado: pedido CONFIRMED, estoque de 10 para 8 e carrinho vazio
    Abrir demo
    Adicionar ao carrinho    p1    1
    Adicionar ao carrinho    p1    2
    Clicar    checkout-btn
    Texto deve ser    order-status    CONFIRMED
    Texto deve ser    stock-p1    Estoque: 8
    Deve estar visível    cart-empty
    Deve estar desabilitado    checkout-btn

Rejeita pedido de produto sem estoque
    [Documentation]    Testado: comprar a caneca, que está com estoque 0 | Esperado: pedido REJECTED com motivo "Estoque indisponível"
    Abrir demo
    Adicionar ao carrinho    p2    1
    Clicar    checkout-btn
    Texto deve ser    order-status    REJECTED
    Deve conter    order    Estoque indisponível

Recusa pagamento acima de R$ 1000 com produtos mockados
    [Documentation]    Testado: API mockada (?products=caros) com notebook de R$ 1500 e checkout dele | Esperado: antifraude recusa, pedido REJECTED por "Pagamento recusado" e estoque devolvido
    Abrir demo    ?products=caros
    Texto deve ser    name-p9    Notebook
    Adicionar ao carrinho    p9    1
    Clicar    checkout-btn
    Texto deve ser    order-status    REJECTED
    Deve conter    order    Pagamento recusado
    Texto deve ser    stock-p9    Estoque: 5

Clique duplo em "Finalizar compra" não gera pedido duplicado
    [Documentation]    Testado: o cliente clica duas vezes seguidas, rapidamente, no botão "Finalizar compra" | Esperado: apenas UM pedido é criado e cobrado
    Abrir demo
    Adicionar ao carrinho    p3    1
    ${btn}=    Elemento    checkout-btn
    Double Click Element    ${btn}
    Aguardar evento    OrderConfirmed
    Quantidade de eventos deve ser    OrderCreated    1
    Quantidade deve ser    [data-test="order"]    1
