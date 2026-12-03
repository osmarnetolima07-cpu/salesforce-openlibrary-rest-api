# Salesforce Library Management System

## Business Context & Solution
End-to-end programmatic Salesforce application built to manage library operations, book catalog enrichment, loan tracking, overdue batch processing, and reader financial summaries. The solution integrates an external REST API with scalable Apex design patterns and a reactive Lightning Web Component (LWC).

---

## Technical Architecture & Components

### 1. External REST API Integration (OpenLibrary)
* **`LivroIntegracaoService.cls`**: Performs asynchronous HTTP `GET` callouts to the OpenLibrary API to fetch book metadata and deserialize JSON responses into Salesforce records (`Livro__c`).
* **`LivroIntegracaoMock.cls` & `LivroIntegracaoTest.cls`**: Unit test suite implementing `HttpCalloutMock` to validate API responses and error handling without live external calls.

### 2. Trigger Handler Pattern & Loan Management
* **`EmprestimoTrigger.trigger` & `EmprestimoTriggerHandler.cls`**: Implements the Trigger Handler pattern with bulkified SOQL/DML operations to manage loan lifecycles (`Emprestimo__c` / `Livro_do_Emprestimo__c`), enforce business rules, and prevent governor limit exceptions.
* **`EmprestimoBibliotecaTest.cls`**: Comprehensive unit tests utilizing `@TestSetup` data factories.

### 3. Asynchronous Batch Processing
* **`BatchAtualizarAtrasosBiblioteca.cls`**: Implements `Database.Batchable` to process high-volume loan records asynchronously, identifying overdue items and updating statuses/penalties at scale.

### 4. Lightning Web Component (LWC) UI
* **`painelFinanceiroLeitor` (`.html`, `.js`, `.js-meta.xml`)**: Interactive user interface displaying reader financial balances and loan status summaries.
* **`PainelLeitorController.cls`**: Apex controller exposing `@AuraEnabled` methods for the LWC frontend.

---

## Full Case Study, Diagrams & Screenshots
For architecture diagrams, business requirements, and UI walkthroughs, view the complete documentation on Notion:
👉 **[View Full Project on Notion](https://app.notion.com/p/Portf-lio-de-Solu-es-Salesforce-Jos-Osmar-Lima-Neto-3dbba7259339809da280d06350409586)**
