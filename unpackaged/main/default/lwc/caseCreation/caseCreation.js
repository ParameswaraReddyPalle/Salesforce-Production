import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent }          from 'lightning/platformShowToastEvent';
import { NavigationMixin }         from 'lightning/navigation';
import { getRecord }               from 'lightning/uiRecordApi';

const CONTACT_FIELDS = ['Contact.AccountId'];

export default class CaseCreation extends NavigationMixin(LightningElement) {
  @api recordId;         // Contact Id from page context
  @track accountId;      // will be pulled via wire

  // Wire to fetch the Contact’s AccountId
  @wire(getRecord, { recordId: '$recordId', fields: CONTACT_FIELDS })
  wiredContact({ data, error }) {
    if (data) {
      this.accountId = data.fields.AccountId.value;
    } else if (error) {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Error loading Contact',
        message: error.body?.message || error.message,
        variant: 'error'
      }));
    }
  }

  handleSuccess(event) {
    this.dispatchEvent(new ShowToastEvent({
      title:   'Case Created',
      message: `Case ID: ${event.detail.id}`,
      variant: 'success'
    }));
    // Navigate to the Home page
    this[NavigationMixin.Navigate]({
      type: 'standard__namedPage',
      attributes: { pageName: 'home' }
    });
  }

  handleError(event) {
    this.dispatchEvent(new ShowToastEvent({
      title:   'Error creating Case',
      message: event.detail.message,
      variant: 'error'
    }));
  }
}