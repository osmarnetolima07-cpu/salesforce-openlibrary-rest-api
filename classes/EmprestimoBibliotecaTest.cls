@isTest
private class EmprestimoBibliotecaTest {

    // Método auxiliar que pega dinamicamente o primeiro valor válido da Picklist Status__c (ex: 'Ativo' ou 'Emprestado')
    private static String obterStatusInicialValido() {
        Schema.DescribeFieldResult fieldResult = Emprestimo__c.Status__c.getDescribe();
        for (Schema.PicklistEntry entry : fieldResult.getPicklistValues()) {
            if (entry.isActive() && entry.getValue() != 'Atrasado' && entry.getValue() != 'Concluído') {
                return entry.getValue();
            }
        }
        return null;
    }

    @TestSetup
    static void configurarDadosTeste() {
        String statusInicial = obterStatusInicialValido();

        // 1. Cria um Leitor (Account) ativo com telefone válido (11 dígitos)
        Account leitor = new Account(
            Name = 'Leitor Teste Automatizado',
            Status__c = 'Ativo',
            Phone = '12345678910'
        );
        insert leitor;

        // 2. Cria um empréstimo vencido há 10 dias (Multa esperada: 10 * 2.50 = R$ 25,00)
        Emprestimo__c empVencido = new Emprestimo__c(
            Conta__c = leitor.Id,
            Data_de_Emprestimo__c = Datetime.now().addDays(-15),
            Data_de_Devolucao__c = Datetime.now().addDays(-10),
            Status__c = statusInicial
        );

        // 3. Cria um empréstimo dentro do prazo (Não deve sofrer multa nem alteração)
        Emprestimo__c empNoPrazo = new Emprestimo__c(
            Conta__c = leitor.Id,
            Data_de_Emprestimo__c = Datetime.now().addDays(-2),
            Data_de_Devolucao__c = Datetime.now().addDays(5),
            Status__c = statusInicial
        );

        insert new List<Emprestimo__c>{ empVencido, empNoPrazo };
    }

    @isTest
    static void testarProcessamentoNoturnoEMulta() {
        String statusInicial = obterStatusInicialValido();

        Account leitorAntes = [SELECT Id, Status__c, Total_Multas_Pendentes__c FROM Account LIMIT 1];
        System.assertEquals('Ativo', leitorAntes.Status__c, 'O leitor deve iniciar com status Ativo.');

        Test.startTest();
        Database.executeBatch(new BatchAtualizarAtrasosBiblioteca(), 200);
        Test.stopTest();

        // 1. Valida se o empréstimo vencido recebeu Status 'Atrasado' e Multa de R$ 25,00
        Emprestimo__c empVencidoAtualizado = [
            SELECT Status__c, Valor_da_Multa__c 
            FROM Emprestimo__c 
            WHERE Data_de_Devolucao__c < TODAY 
            LIMIT 1
        ];
        System.assertEquals('Atrasado', empVencidoAtualizado.Status__c, 'O empréstimo vencido deveria estar como Atrasado.');
        System.assertEquals(25.00, empVencidoAtualizado.Valor_da_Multa__c, 'A multa para 10 dias de atraso deveria ser R$ 25,00.');

        // 2. Valida se o empréstimo dentro do prazo permaneceu intacto
        Emprestimo__c empNoPrazoAtualizado = [
            SELECT Status__c, Valor_da_Multa__c 
            FROM Emprestimo__c 
            WHERE Data_de_Devolucao__c > TODAY 
            LIMIT 1
        ];
        System.assertEquals(statusInicial, empNoPrazoAtualizado.Status__c, 'O empréstimo no prazo não deve ser alterado.');

        // 3. Valida se o Leitor teve as multas somadas e foi suspenso automaticamente
        Account leitorDepois = [SELECT Status__c, Total_Multas_Pendentes__c FROM Account WHERE Id = :leitorAntes.Id];
        System.assertEquals(25.00, leitorDepois.Total_Multas_Pendentes__c, 'O total de multas pendentes na conta deve ser R$ 25,00.');
        System.assertEquals('Suspenso', leitorDepois.Status__c, 'O leitor deveria ser suspenso por ultrapassar R$ 20,00 em multas.');
    }
}