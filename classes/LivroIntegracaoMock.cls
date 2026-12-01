@isTest
global class LivroIntegracaoMock implements HttpCalloutMock {
    
    global HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');
        res.setStatusCode(200);
        
        String jsonSimulado = '{' +
            '"ISBN:9780132350884": {' +
                '"title": "Clean Code: A Handbook of Agile Software Craftsmanship",' +
                '"authors": [' +
                    '{"name": "Robert C. Martin"}' +
                ']' +
            '}' +
        '}';
        
        res.setBody(jsonSimulado);
        return res;
    }
}