public class BatchAtualizarAtrasosBiblioteca implements Database.Batchable<SObject>, Database.Stateful {

    // Variável de estado mantida entre os lotes graças à interface Database.Stateful
    private Integer totalRegistrosProcessados = 0;

    /**
     * 1. START: Coleta todos os empréstimos em aberto cuja data de devolução já venceu.
     * Permite consultar até 50 milhões de registros sem atingir limites de SOQL.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Status__c, Data_de_Devolucao__c 
            FROM Emprestimo__c 
            WHERE Status__c != 'Atrasado' 
            AND Status__c != 'Concluído'
            AND Data_de_Devolucao__c < TODAY
        ]);
    }

    /**
     * 2. EXECUTE: Processa cada lote (padrão de 200 registros por execução).
     * Ao executar o DML 'update', dispara automaticamente a EmprestimoTrigger!
     */
    public void execute(Database.BatchableContext bc, List<Emprestimo__c> escopo) {
        for (Emprestimo__c emp : escopo) {
            emp.Status__c = 'Atrasado';
            totalRegistrosProcessados++;
        }

        if (!escopo.isEmpty()) {
            update escopo;
        }
    }

    /**
     * 3. FINISH: Executado uma única vez após o término de todos os lotes.
     */
    public void finish(Database.BatchableContext bc) {
        System.debug('=== PROCESSAMENTO NOTURNO CONCLUÍDO ===');
        System.debug('Total de empréstimos marcados como atrasados: ' + totalRegistrosProcessados);
    }
}