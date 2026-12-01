public with sharing class PainelLeitorController {

    public class ResumoLeitorWrapper {
        @AuraEnabled public String statusConta;
        @AuraEnabled public Decimal totalMultas;
        @AuraEnabled public List<Emprestimo__c> emprestimos;
    }

    @AuraEnabled(cacheable=true)
    public static ResumoLeitorWrapper obterDadosLeitor(Id accountId) {
        ResumoLeitorWrapper resumo = new ResumoLeitorWrapper();

        Account acc = [
            SELECT Id, Status__c, Total_Multas_Pendentes__c 
            FROM Account 
            WHERE Id = :accountId 
            LIMIT 1
        ];

        resumo.statusConta = acc.Status__c;
        resumo.totalMultas = (acc.Total_Multas_Pendentes__c != null) ? acc.Total_Multas_Pendentes__c : 0;

        resumo.emprestimos = [
            SELECT Id, Name, Data_de_Emprestimo__c, Data_de_Devolucao__c, Status__c, Valor_da_Multa__c
            FROM Emprestimo__c
            WHERE Conta__c = :accountId
            ORDER BY Data_de_Devolucao__c DESC
        ];

        return resumo;
    }

    @AuraEnabled
    public static void quitarMultasEReativar(Id accountId) {
        try {
            // 1. Zera o saldo devedor e reativa a conta do leitor
            Account acc = new Account(
                Id = accountId,
                Status__c = 'Ativo',
                Total_Multas_Pendentes__c = 0
            );
            update acc;

            // 2. Zera as multas e encerra os empréstimos atrasados como 'Concluído'
            // Isso aciona o Flow de reposição de estoque de forma segura e evita novas cobranças no Batch
            List<Emprestimo__c> emprestimosAtrasados = [
                SELECT Id, Status__c, Valor_da_Multa__c 
                FROM Emprestimo__c 
                WHERE Conta__c = :accountId 
                AND (Status__c = 'Atrasado' OR Valor_da_Multa__c > 0)
            ];

            for (Emprestimo__c emp : emprestimosAtrasados) {
                emp.Status__c = 'Concluído';
                emp.Valor_da_Multa__c = 0;
            }

            if (!emprestimosAtrasados.isEmpty()) {
                update emprestimosAtrasados;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}