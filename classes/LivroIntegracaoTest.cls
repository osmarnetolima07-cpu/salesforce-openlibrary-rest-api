@isTest
private class LivroIntegracaoTest {

    @isTest
    static void testarBuscaLivroPorISBNComSucesso() {
        // 1. Registra o Mock que simulará a resposta da Open Library API
        Test.setMock(HttpCalloutMock.class, new LivroIntegracaoMock());

        // 2. Cria o livro de teste (ajuste campos obrigatórios da sua Org, se houver)
        Livro__c novoLivro = new Livro__c(
            Name = 'Aguardando API',
            ISBN__c = '978-0132350884'
        );

        // 3. Executa a inserção e força a conclusão do @future no stopTest()
        Test.startTest();
        insert novoLivro;
        Test.stopTest();

        // 4. Consulta o registro atualizado no banco de testes e valida os campos
        Livro__c livroAtualizado = [
            SELECT Name, Autor__c 
            FROM Livro__c 
            WHERE Id = :novoLivro.Id
        ];

        System.assertEquals(
            'Clean Code: A Handbook of Agile Software Craftsmanship', 
            livroAtualizado.Name, 
            'O título do livro deveria ter sido atualizado pelo JSON da API.'
        );
        System.assertEquals(
            'Robert C. Martin', 
            livroAtualizado.Autor__c, 
            'O autor do livro deveria ter sido preenchido pelo JSON da API.'
        );
    }

    @isTest
    static void testarAtualizacaoDeISBN() {
        Test.setMock(HttpCalloutMock.class, new LivroIntegracaoMock());

        Livro__c livro = new Livro__c(
            Name = 'Livro Sem ISBN Inicial'
        );
        insert livro;

        Test.startTest();
        livro.ISBN__c = '9780132350884';
        update livro;
        Test.stopTest();

        Livro__c livroAtualizado = [
            SELECT Name, Autor__c 
            FROM Livro__c 
            WHERE Id = :livro.Id
        ];

        System.assertEquals('Robert C. Martin', livroAtualizado.Autor__c);
    }
}