trigger EmprestimoTrigger on Emprestimo__c (before update, after update) {

    if (Trigger.isBefore && Trigger.isUpdate) {
        EmprestimoTriggerHandler.calcularMultasAtraso(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isUpdate) {
        EmprestimoTriggerHandler.verificarSuspensaoLeitores(Trigger.new, Trigger.oldMap);
    }
}