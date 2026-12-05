*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    API (mock)

*** Test Cases ***
Carrega os dados iniciais da API real
    [Documentation]    Testado: abrir a página sem mocks | Esperado: 3 chamadas GET (products, accounts, posts) com HTTP 200, nenhuma mockada, e 3 produtos na tela
    Abrir demo
    ${call}=    Chamada da API    products
    Should Be Equal As Integers    ${call}[status]    200
    Should Not Be True    ${call}[mocked]
    Should Be Equal    ${call}[url]    api/products.json
    Quantidade deve ser    [data-test="products"] [data-test^="product-"]    3

Exibe estado de carregamento enquanto a API responde
    [Documentation]    Testado: API de produtos mockada com atraso de 1,5s (?products=lento) | Esperado: "Carregando dados da API..." visível e depois some
    Abrir demo    ?products=lento    aguardar_api=${False}
    Deve estar visível    api-loading
    Aguardar API carregar
    Deve estar visível    product-p9
    ${call}=    Chamada da API    products
    Should Be True    ${call}[ms] >= 1400    Atraso do mock não foi aplicado (${call}[ms] ms)

Exibe erro quando a API falha e recupera com "Tentar novamente"
    [Documentation]    Testado: API de produtos mockada com HTTP 500 (?products=500); depois "Tentar novamente" usa a API real | Esperado: mensagem de erro com HTTP 500; após o retry os produtos aparecem
    Abrir demo    ?products=500    aguardar_api=${False}
    Deve conter    api-error    HTTP 500
    Deve estar visível    products-empty
    Clicar    retry-api
    Não deve estar visível    api-status
    Deve estar visível    product-p1
    ${calls}=    Chamadas da API
    Should Be Equal As Integers    ${calls}[-1][status]    200

Lida com catálogo vazio
    [Documentation]    Testado: API de produtos mockada com lista vazia (?products=vazio) | Esperado: "Nenhum produto disponível" e checkout desabilitado
    Abrir demo    ?products=vazio
    Deve estar visível    products-empty
    Deve estar desabilitado    checkout-btn

Não chama a API de novo quando o estado já existe
    [Documentation]    Testado: recarregar a página após adicionar item ao carrinho | Esperado: carrinho preservado e nenhuma nova requisição à API
    Abrir demo
    Adicionar ao carrinho    p1    1
    Reload Page
    Texto deve ser    cart-count    1
    ${calls}=    Chamadas da API
    Length Should Be    ${calls}    0
