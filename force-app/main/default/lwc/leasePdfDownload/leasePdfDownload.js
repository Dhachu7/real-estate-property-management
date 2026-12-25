import { LightningElement, api } from 'lwc';

export default class LeasePdfDownload extends LightningElement {
    @api agreementNumber;
    @api disabled = false;

    get downloadTitle() {
        return this.agreementNumber ? 'Download ' + this.agreementNumber + '.pdf' : 'Download PDF';
    }

    requestDownload() {
        if (!this.disabled) {
            this.dispatchEvent(new CustomEvent('downloadrequest'));
        }
    }
}
