import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import obterDadosLeitor from '@salesforce/apex/PainelLeitorController.obterDadosLeitor';
import quitarMultasEReativar from '@salesforce/apex/PainelLeitorController.quitarMultasEReativar';

const COLUNAS = [
    { label: 'Código', fieldName: 'Name', type: 'text' },
    { label: 'Empréstimo', fieldName: 'Data_de_Emprestimo__c', type: 'date' },
    { label: 'Devolução Prevista', fieldName: 'Data_de_Devolucao__c', type: 'date' },
    { label: 'Status', fieldName: 'Status__c', type: 'text' },
    {
        label: 'Multa',
        fieldName: 'Valor_da_Multa__c',
        type: 'currency',
        typeAttributes: { currencyCode: 'BRL' }
    }
];

export default class PainelFinanceiroLeitor extends LightningElement {
    @api recordId; // Captura automaticamente o ID da Account aberta na tela
    colunas = COLUNAS;

    statusConta = '';
    totalMultas = 0;
    emprestimos = [];
    dadosCarregados = false;
    carregando = false;

    wiredDadosResult; // Guarda a referência do @wire para atualizar com refreshApex

    @wire(obterDadosLeitor, { accountId: '$recordId' })
    wiredLeitor(result) {
        this.wiredDadosResult = result;
        const { data, error } = result;

        if (data) {
            this.statusConta = data.statusConta || 'Ativo';
            this.totalMultas = data.totalMultas || 0;
            this.emprestimos = data.emprestimos || [];
            this.dadosCarregados = true;
        } else if (error) {
            this.exibirToast('Erro ao carregar dados', this.extrairMensagemErro(error), 'error');
        }
    }

    get classeAlertaStatus() {
        const base = 'slds-box slds-theme_alert-texture ';
        return this.statusConta === 'Suspenso'
            ? base + 'slds-theme_error'
            : base + 'slds-theme_success';
    }

    get exibirBotaoQuitar() {
        return this.statusConta === 'Suspenso' || this.totalMultas > 0;
    }

    get temEmprestimos() {
        return this.emprestimos && this.emprestimos.length > 0;
    }

    get quantidadeEmprestimos() {
        return this.emprestimos ? this.emprestimos.length : 0;
    }

    async handleQuitarMultas() {
        this.carregando = true;
        try {
            await quitarMultasEReativar({ accountId: this.recordId });
            this.exibirToast(
                'Pendências Quitadas!',
                'As multas foram zeradas e o leitor foi reativado com sucesso.',
                'success'
            );
            // Atualiza os dados do LWC e os campos padrão da página da Account sem F5
            await refreshApex(this.wiredDadosResult);
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
        } catch (error) {
            this.exibirToast('Erro ao quitar multas', this.extrairMensagemErro(error), 'error');
        } finally {
            this.carregando = false;
        }
    }

    exibirToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    extrairMensagemErro(error) {
        if (error?.body?.message) return error.body.message;
        return 'Ocorreu um erro inesperado na operação.';
    }
}