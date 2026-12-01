public with sharing class EmprestimoTriggerHandler {

    private static final Decimal VALOR_MULTA_DIARIA = 2.50;
    private static final Decimal LIMITE_SUSPENSAO = 20.00;

    // Método 1 (Before Update): Calcula a multa na memória antes de gravar no banco
    public static void calcularMultasAtraso(List<Emprestimo__c> novosEmprestimos, Map<Id, Emprestimo__c> mapaAntigo) {
        Date hoje = Date.today();

        for (Emprestimo__c emp : novosEmprestimos) {
            Emprestimo__c empAntigo = mapaAntigo.get(emp.Id);

            if (emp.Status__c == 'Atrasado' && empAntigo.Status__c != 'Atrasado') {
                if (emp.Data_de_Devolucao__c != null) {
                    Date dataPrevista = emp.Data_de_Devolucao__c.date();
                    Integer diasAtraso = dataPrevista.daysBetween(hoje);

                    if (diasAtraso > 0) {
                        emp.Valor_da_Multa__c = diasAtraso * VALOR_MULTA_DIARIA;
                    } else {
                        emp.Valor_da_Multa__c = 0;
                    }
                }
            }
        }
    }

    // Método 2 (After Update): Soma as multas da Account e suspende se passar de R$ 20,00
    public static void verificarSuspensaoLeitores(List<Emprestimo__c> novosEmprestimos, Map<Id, Emprestimo__c> mapaAntigo) {
        Set<Id> idsContasAfetadas = new Set<Id>();

        for (Emprestimo__c emp : novosEmprestimos) {
            Emprestimo__c empAntigo = mapaAntigo.get(emp.Id);

            if (emp.Status__c == 'Atrasado' && empAntigo.Status__c != 'Atrasado' && emp.Conta__c != null) {
                idsContasAfetadas.add(emp.Conta__c);
            }
        }

        if (idsContasAfetadas.isEmpty()) {
            return;
        }

        Map<Id, Decimal> somaMultasPorConta = new Map<Id, Decimal>();
        for (Id accId : idsContasAfetadas) {
            somaMultasPorConta.put(accId, 0);
        }

        for (Emprestimo__c empAtrasado : [
            SELECT Id, Conta__c, Valor_da_Multa__c 
            FROM Emprestimo__c 
            WHERE Conta__c IN :idsContasAfetadas 
            AND Status__c = 'Atrasado'
        ]) {
            Decimal multaAtual = (empAtrasado.Valor_da_Multa__c != null) ? empAtrasado.Valor_da_Multa__c : 0;
            Decimal totalAcumulado = somaMultasPorConta.get(empAtrasado.Conta__c) + multaAtual;
            somaMultasPorConta.put(empAtrasado.Conta__c, totalAcumulado);
        }

        List<Account> contasParaAtualizar = new List<Account>();

        for (Id accId : somaMultasPorConta.keySet()) {
            Decimal totalMultas = somaMultasPorConta.get(accId);
            Account acc = new Account(
                Id = accId,
                Total_Multas_Pendentes__c = totalMultas
            );

            if (totalMultas > LIMITE_SUSPENSAO) {
                acc.Status__c = 'Suspenso';
            }

            contasParaAtualizar.add(acc);
        }

        if (!contasParaAtualizar.isEmpty()) {
            update contasParaAtualizar;
        }
    }
}