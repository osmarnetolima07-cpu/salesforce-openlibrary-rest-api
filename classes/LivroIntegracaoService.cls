public with sharing class LivroIntegracaoService {

    // @future(callout=true) permite chamadas HTTP externas em segundo plano a partir de Triggers
    @future(callout=true)
    public static void preencherDadosPorISBN(Set<Id> livroIds) {
        List<Livro__c> livrosParaConsultar = [
            SELECT Id, Name, ISBN__c, Autor__c 
            FROM Livro__c 
            WHERE Id IN :livroIds 
            AND ISBN__c != null
        ];

        List<Livro__c> livrosAtualizados = new List<Livro__c>();

        for (Livro__c livro : livrosParaConsultar) {
            String isbnLimpo = livro.ISBN__c.replaceAll('[^0-9Xx]', '');
            String chaveIsbn = 'ISBN:' + isbnLimpo;
            String endpoint = 'https://openlibrary.org/api/books?bibkeys=' + chaveIsbn + '&format=json&jscmd=data';

            HttpRequest req = new HttpRequest();
            req.setEndpoint(endpoint);
            req.setMethod('GET');
            req.setTimeout(10000);

            try {
                Http http = new Http();
                HttpResponse res = http.send(req);

                if (res.getStatusCode() == 200) {
                    Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());

                    if (payload.containsKey(chaveIsbn)) {
                        Map<String, Object> dadosLivro = (Map<String, Object>) payload.get(chaveIsbn);

                        // Preenche o Título oficial (limitado a 80 caracteres do campo Name padrão)
                        if (dadosLivro.containsKey('title')) {
                            String tituloApi = (String) dadosLivro.get('title');
                            livro.Name = tituloApi.abbreviate(80);
                        }

                        // Preenche o primeiro Autor encontrado na lista 'authors'
                        if (dadosLivro.containsKey('authors')) {
                            List<Object> autores = (List<Object>) dadosLivro.get('authors');
                            if (!autores.isEmpty()) {
                                Map<String, Object> primeiroAutor = (Map<String, Object>) autores[0];
                                livro.Autor__c = ((String) primeiroAutor.get('name')).abbreviate(100);
                            }
                        }

                        livrosAtualizados.add(livro);
                    }
                } else {
                    System.debug('Falha na API OpenLibrary. Status HTTP: ' + res.getStatusCode());
                }
            } catch (Exception e) {
                System.debug('Erro ao executar Callout ISBN: ' + e.getMessage());
            }
        }

        if (!livrosAtualizados.isEmpty()) {
            update livrosAtualizados;
        }
    }
}