trigger LivroTrigger on Livro__c (after insert, after update) {
    // Impede loop recursivo quando o método @future atualizar o registro
    if (System.isFuture() || System.isBatch()) {
        return;
    }

    Set<Id> livrosParaBuscar = new Set<Id>();

    for (Livro__c livro : Trigger.new) {
        if (Trigger.isInsert && String.isNotBlank(livro.ISBN__c)) {
            livrosParaBuscar.add(livro.Id);
        } else if (Trigger.isUpdate) {
            Livro__c livroAntigo = Trigger.oldMap.get(livro.Id);
            if (String.isNotBlank(livro.ISBN__c) && livro.ISBN__c != livroAntigo.ISBN__c) {
                livrosParaBuscar.add(livro.Id);
            }
        }
    }

    if (!livrosParaBuscar.isEmpty()) {
        LivroIntegracaoService.preencherDadosPorISBN(livrosParaBuscar);
    }
}