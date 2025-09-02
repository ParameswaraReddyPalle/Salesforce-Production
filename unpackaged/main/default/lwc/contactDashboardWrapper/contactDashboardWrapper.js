import { LightningElement, api, track } from 'lwc';

export default class ContactDashboardWrapper extends LightningElement {
  @api recordId;
  @api objectApiName;

  // control flags
  @track showStep1       = true;
  @track showCaseCreation = false;
  @track showDashboard   = false;

  // user clicked Authenticated
  handleAuthSuccess() {
    this.showStep1       = false;
    this.showDashboard   = true;
    this.showCaseCreation = false;
  }

  // user clicked Not Authenticated
  handleAuthFail() {
    this.showStep1        = false;
    this.showDashboard    = false;
    this.showCaseCreation = true;
  }
}