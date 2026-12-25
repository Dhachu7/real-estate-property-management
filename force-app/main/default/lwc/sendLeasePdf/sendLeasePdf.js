import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadScript } from 'lightning/platformResourceLoader';
import currency from '@salesforce/i18n/currency';
import library from '@salesforce/resourceUrl/jsPdfLibrary';
import { buildLeasePdf } from 'c/leasePdfBuilder';
import getLease from '@salesforce/apex/LeasePdfEmailService.getLease';
import sendPdf from '@salesforce/apex/LeasePdfEmailService.sendPdf';

export default class SendLeasePdf extends LightningElement {
    _recordId;
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (this.isConnected) this.prepare();
    }

    connectedCallback() {
        this.prepare();
    }
    lease;
    error;
    started = false;
    sending = false;

    async prepare() {
        if (!this.recordId || this.started) return;
        this.started = true;
        try {
            const [row] = await Promise.all([getLease({ leaseId: this.recordId }), loadScript(this, library)]);
            if (!window.jspdf?.jsPDF) throw new Error();
            if (!row.Tenant__r?.Email__c) {
                this.error = 'Add an email address to the tenant, then reopen this action.';
                return;
            }
            this.lease = {
                id: row.Id, number: row.Name, property: row.Property__r.Name,
                tenant: row.Tenant__r.Name, email: row.Tenant__r.Email__c,
                rent: row.Agreed_Monthly_Rent__c, start: row.Start_Date__c,
                end: row.End_Date__c, terms: row.Terms__c, currency, version: row.LastModifiedDate
            };
        } catch (e) {
            this.error = 'Unable to prepare the PDF. Check access to the lease, tenant, property and email service.';
        }
    }

    get busy() {
        return this.sending || (!this.lease && !this.error);
    }

    get disabled() {
        return this.busy || Boolean(this.error);
    }

    close() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    async send() {
        if (this.disabled) return;
        this.sending = true;
        try {
            const pdf = buildLeasePdf(window.jspdf.jsPDF, this.lease);
            const pdfBase64 = pdf.output('datauristring').split(',')[1];
            if (pdfBase64.length > 1333336) {
                this.error = 'This PDF exceeds the 1 MB email limit. Use Download PDF instead.';
                return;
            }
            await sendPdf({
                leaseId: this.lease.id, expectedVersion: this.lease.version,
                expectedEmail: this.lease.email, pdfBase64
            });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Email queued', message: 'Salesforce accepted the lease email for ' + this.lease.email,
                variant: 'success'
            }));
            this.close();
        } catch (e) {
            this.error = e.body?.message || 'Unable to confirm sending. Check before trying again.';
        } finally {
            this.sending = false;
        }
    }
}
