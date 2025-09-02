import { LightningElement, api, track } from 'lwc';
import getCallerInfo from '@salesforce/apex/CallerAuthenticationController.getCallerInfo';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CallerAuthenticationPopup extends LightningElement {
    @api recordId;  // Automatically gets the Contact recordId from the page
    @track showPopup = false;
    @track showDetails = false;
    @track callerData = {};  // This will hold the data from the Apex method

    // Launch Popup
    launchPopup() {
        this.showPopup = true;
        this.showDetails = false;
        this.loadCallerInfo();
    }

    // Handle when user clicks "Authenticated"
    handleAuthenticated() {
        this.showPopup = false;
        this.showDetails = true;
        this.showToast('Success', 'Caller authenticated successfully', 'success');
    }

    // Handle when user clicks "Not Authenticated"
    handleNotAuthenticated() {
        this.showPopup = false;
        this.showDetails = false;
        this.showToast('Error', 'Caller not authenticated', 'error');
    }

    // Fetch caller data using Apex and the Contact recordId
    loadCallerInfo() {
        getCallerInfo({ contactId: this.recordId })  // Pass the Contact ID
            .then(result => {
                this.callerData = result;
            })
            .catch(error => {
                console.error('Error fetching caller info:', error);
            });
    }

    // Show toast message
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(event);
    }
}