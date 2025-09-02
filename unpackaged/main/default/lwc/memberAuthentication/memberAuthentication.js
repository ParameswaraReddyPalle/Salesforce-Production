import { LightningElement, api, track } from 'lwc';
import getCallerInfo1 from '@salesforce/apex/CallerAuthenticationController.getCallerInfo1';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class MemberAuthentication extends LightningElement {
  @api recordId;
  @track callerData  = {};
  @track showAuthCard = true;

  connectedCallback() {
    getCallerInfo1({ contactId: this.recordId })
      .then(data => {
        this.callerData = data;
      })
      .catch(err => {
        this.dispatchEvent(
          new ShowToastEvent({
            title:   'Error loading data',
            message: err.body?.message || err.message,
            variant: 'error'
          })
        );
      });
  }

  handleAuthenticated() {
    this.showAuthCard = false;
    this.dispatchEvent(new CustomEvent('authenticated'));
  }

  handleNotAuthenticated() {
    this.dispatchEvent(
      new ShowToastEvent({
        title:   'Not Authenticated',
        message: 'User could not be verified.',
        variant: 'error'
      })
    );
    this.dispatchEvent(new CustomEvent('notauthenticated'));
  }
}