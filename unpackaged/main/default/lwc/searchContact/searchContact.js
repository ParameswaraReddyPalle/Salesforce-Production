import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { updateRecord }     from 'lightning/uiRecordApi';
import { ShowToastEvent }   from 'lightning/platformShowToastEvent';
import searchContacts       from '@salesforce/apex/ContactSearchController.searchContacts';

export default class SearchContact extends NavigationMixin(LightningElement) {
  @api recordId;       // VoiceCall Id when on a VoiceCall page
  @track firstName = '';
  @track lastName  = '';
  @track zipCode   = '';
  @track contacts  = [];
  @track noResults = false;

  @wire(CurrentPageReference) pageRef;

  handleFirstNameChange(e) { this.firstName = e.target.value; }
  handleLastNameChange(e)  { this.lastName  = e.target.value; }
  handleZipCodeChange(e)   { this.zipCode   = e.target.value; }

  handleSearch() {
    searchContacts({
      firstName: this.firstName,
      lastName:  this.lastName,
      zipCode:   this.zipCode
    })
    .then(result => {
      this.contacts  = result;
      this.noResults = result.length === 0;
    })
    .catch(() => {
      this.contacts  = [];
      this.noResults = true;
    });
  }

  get isVoiceCallPage() {
    return this.pageRef?.attributes?.objectApiName === 'VoiceCall' && this.recordId;
  }

  handleContactClick(e) {
    const contactId = e.currentTarget.dataset.id;

    if (this.isVoiceCallPage) {
      updateRecord({
        fields: {
          Id:              this.recordId,
          RelatedRecordId: contactId
        }
      })
      .then(() => {
        // Immediately navigate into the contact—no success toast
        this[NavigationMixin.Navigate]({
          type: 'standard__recordPage',
          attributes: {
            recordId:      contactId,
            objectApiName: 'Contact',
            actionName:    'view'
          }
        });
      })
      .catch(error => {
        this.dispatchEvent(new ShowToastEvent({
          title:   'Error linking',
          message: error.body?.message || error.message,
          variant: 'error'
        }));
      });
    } else {
      // On any other page just navigate
      this[NavigationMixin.Navigate]({
        type: 'standard__recordPage',
        attributes: {
          recordId:      contactId,
          objectApiName: 'Contact',
          actionName:    'view'
        }
      });
    }
  }
}