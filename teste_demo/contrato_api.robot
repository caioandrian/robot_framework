*** Settings ***
Documentation     Contrato da API da demo: requisições HTTP diretas (RequestsLibrary), sem navegador.
Library           RequestsLibrary
Library           Collections
Suite Setup       Create Session    demo    http://localhost:5173    disable_warnings=1
Metadata          Área    Contrato da API

*** Test Cases ***
GET products retorna catálogo válido
    [Documentation]    Testado: GET /api/products.json | Esperado: HTTP 200, JSON, ids únicos e campos com tipos corretos
    ${resp}=    GET On Session    demo    /api/products.json    expected_status=200
    Should Contain    ${resp.headers}[Content-Type]    application/json
    ${produtos}=    Set Variable    ${resp.json()}
    Should Not Be Empty    ${produtos}
    ${ids}=    Create List
    FOR    ${p}    IN    @{produtos}
        Dictionary Should Contain Key    ${p}    name
        Should Match Regexp    ${p}[id]    ^p\\d+$
        Should Be True    isinstance($p['price'], (int, float)) and $p['price'] > 0
        Should Be True    isinstance($p['stock'], int) and $p['stock'] >= 0
        Append To List    ${ids}    ${p}[id]
    END
    List Should Not Contain Duplicates    ${ids}

GET accounts retorna saldos numéricos não negativos
    [Documentation]    Testado: GET /api/accounts.json | Esperado: HTTP 200 com contas alice e bob e saldos >= 0
    ${resp}=    GET On Session    demo    /api/accounts.json    expected_status=200
    ${contas}=    Set Variable    ${resp.json()}
    Dictionaries Should Be Equal    ${{ dict.fromkeys($contas) }}    ${{ dict.fromkeys(['alice', 'bob']) }}
    FOR    ${saldo}    IN    @{contas.values()}
        Should Be True    isinstance($saldo, (int, float)) and $saldo >= 0
    END

GET posts retorna posts no schema esperado
    [Documentation]    Testado: GET /api/posts.json | Esperado: HTTP 200 e cada post com id, title, author, replies (lista), likes e liked
    ${resp}=    GET On Session    demo    /api/posts.json    expected_status=200
    FOR    ${post}    IN    @{resp.json()}
        FOR    ${campo}    IN    id    title    author    replies    likes    liked
            Dictionary Should Contain Key    ${post}    ${campo}
        END
        Should Be True    isinstance($post['replies'], list) and isinstance($post['liked'], bool)
    END

Cenários de mock seguem o envelope status/delay/body
    [Documentation]    Testado: todos os arquivos em app/api/mocks | Esperado: cada cenário tem status HTTP numérico, delay >= 0 e body
    @{arquivos}=    Evaluate    sorted(p.relative_to('app').as_posix() for p in pathlib.Path('app/api/mocks').rglob('*.json'))    modules=pathlib
    Should Not Be Empty    ${arquivos}
    FOR    ${arq}    IN    @{arquivos}
        ${resp}=    GET On Session    demo    /${arq}    expected_status=200
        ${env}=    Set Variable    ${resp.json()}
        Dictionary Should Contain Key    ${env}    body
        Should Be True    100 <= $env['status'] <= 599 and $env.get('delay', 0) >= 0    Envelope inválido em ${arq}
    END

Recurso inexistente responde 404
    [Documentation]    Testado: GET /api/inexistente.json | Esperado: HTTP 404
    GET On Session    demo    /api/inexistente.json    expected_status=404
