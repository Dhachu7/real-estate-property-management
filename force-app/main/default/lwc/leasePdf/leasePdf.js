import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { CloseActionScreenEvent } from 'lightning/actions';
import { loadScript } from 'lightning/platformResourceLoader';
import library from '@salesforce/resourceUrl/jsPdfLibrary';
import currency from '@salesforce/i18n/currency';
import { buildLeasePdf } from 'c/leasePdfBuilder';

const fields = ['Name', 'Property__r.Name', 'Tenant__r.Name', 'Agreed_Monthly_Rent__c',
    'Start_Date__c', 'End_Date__c', 'Terms__c'].map(name => 'Lease_Agreement__c.' + name);

export default class LeasePdf extends LightningElement {
    @api recordId;
    lease;
    error;
    loading;
    ready = false;

    renderedCallback() {
        if (this.loading) return;
        this.loading = loadScript(this, library).then(() => {
            if (!window.jspdf?.jsPDF) throw new Error();
            this.ready = true;
        }).catch(() => {
            this.error = 'Could not load the PDF library. Close this dialog and try again.';
        });
    }

    @wire(getRecord, { recordId: '$recordId', fields })
    readLease({ data, error }) {
        if (error) {
            this.error = 'Unable to read the lease. Check access to the agreement, property and tenant.';
        } else if (data) {
            const [number, property, tenant, rent, start, end, terms] =
                fields.map(field => getFieldValue(data, field));
            if (!number || !property || !tenant || rent == null || !start || !end || !terms) {
                this.error = 'Check the lease fields and your access to the related property and tenant.';
                return;
            }
            this.lease = { number, property, tenant, rent, start, end, terms, currency };
        }
    }

    get disabled() {
        return !this.lease || !this.ready || Boolean(this.error);
    }

    close() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    download() {
        if (this.disabled) return;
        try {
            const pdf = buildLeasePdf(window.jspdf.jsPDF, this.lease);
            const url = URL.createObjectURL(new Blob([pdf.output('arraybuffer')], { type: 'application/pdf' }));
            const link = document.createElement('a');
            link.href = url;
            link.download = this.lease.number + '.pdf';
            link.click();
            setTimeout(() => URL.revokeObjectURL(url), 30000);
            this.close();
        } catch (e) {
            this.error = 'Could not create the PDF. Check your lease details and browser download settings.';
        }
    }
}
