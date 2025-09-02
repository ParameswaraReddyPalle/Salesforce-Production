import { LightningElement, api, track, wire } from 'lwc';
import getContactId from '@salesforce/apex/CreateCaseHelper.getContactId';
import getCasesForRecentChat
  from '@salesforce/apex/CreateCaseHelper.getCasesForRecentChat';
import getNotes   from '@salesforce/apex/CreateCaseHelper.getNotes';
import createCase  from '@salesforce/apex/CreateCaseHelper.createCase';
import saveChatNote    from '@salesforce/apex/CreateCaseHelper.saveChatNote';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex }    from '@salesforce/apex';

export default class CaseCreationFromChatRaj extends LightningElement {
  @api recordId;

  // ─── NEW NOTE STATE ─────────────────────────
  @track newNote       = '';
  @track newSource     = 'Phone';
  @track newIntent     = '';
  @track newNoteStatus = 'Unresolved';
  @track caseIntent = '';
  // ─── CASE FORM STATE ────────────────────────
  @track showCaseForm   = false;
  @track caseDescription = '';
  @track caseTier        = '';
  @track caseStatus      = 'New';

  // ─── RECENT INTERACTION CASES ──────────────
  @track createdCases      = [];
  createdCasesResult;
  contactId;

  @wire(getContactId, { recordId: '$recordId' })
    wiredContact({ error, data }) {
        if (data) {
            this.contactId = data;
            console.log('ContactID' + this.contactId );
           // this.fetchNotes();
        } else if (error) {
            console.error('Error fetching contact from custom field', error);
        }
    }

  // ─── WIRE IN “cases for the most recent call” ─
  @wire(getCasesForRecentChat, { chatId: '$recordId' })
  wiredCases(result) {
    this.createdCasesResult = result;
    const { data, error } = result;
    if (data) {
      this.createdCases = data.map(c => ({
        Id:          c.Id,
        CaseNumber:  c.CaseNumber,
        Status:      c.Status,
        CreatedDate: new Date(c.CreatedDate).toLocaleString(),
        url:         '/' + c.Id
      }));
    } else if (error) {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Error loading cases',
        message: error.body?.message || error,
        variant: 'error'
      }));
    }
  }

  // ─── TOGGLE CASE FORM ───────────────────────
  toggleCaseForm() {
    this.showCaseForm = !this.showCaseForm;
  }
  handleCancelCase() {
    this.showCaseForm = false;
  }

  // ─── SHARED FIELD HANDLER ───────────────────
  handleFieldChange(e) {
    this[e.target.name] = e.detail.value;
  }

  // ─── NOTE ACTIONS ───────────────────────────
  handleCancel() {
    // keep newNote text, just reset metadata
    this.newIntent     = '';
    this.newNoteStatus = 'Unresolved';
  }
  handleSaveNote() {
    saveChatNote({
      chatId:  this.recordId,
      notes:      this.newNote,
      intent:     this.newIntent,
      noteStatus: this.newNoteStatus
    })
    .then(() => {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Note saved',
        variant: 'success'
      }));
      // note text remains so agent can continue editing
    })
    .catch(err => {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Error saving note',
        message: err.body?.message || err.message,
        variant: 'error'
      }));
    });
  }

  // ─── CASE ACTIONS ───────────────────────────
  handleSubmitCase() {
  createCase({
    contactId:   this.contactId,
    description: this.caseDescription,
    tier:        this.caseTier,
    status:      this.caseStatus,
    intent:      this.caseIntent,
    chatId:      this.recordId
  })
  .then(() => refreshApex(this.createdCasesResult))
  .then(() => {
    this.dispatchEvent(new ShowToastEvent({
      title:   'Case created',
      variant: 'success'
    }));
    // reset form inputs
    this.caseDescription = '';
    this.caseTier        = '';
    this.caseStatus      = 'New';
    // **collapse the form back to just the header button**
    this.showCaseForm    = false;
  })
  .catch(err => {
    this.dispatchEvent(new ShowToastEvent({
      title:   'Error creating case',
      message: err.body?.message || err.message,
      variant: 'error'
    }));
  });
}


  // ─── PICKLIST OPTIONS & GETTERS ────────────
  get sourceOptions() {
    return [
      { label: 'Phone', value: 'Phone' },
      { label: 'Chat',  value: 'Chat'  }
    ];
  }
  get intentOptions() {
    return [
      { label: 'Rewards Activity', value: 'Rewards Activity'  },
      { label: 'Card transactions', value: 'Card transactions' },
      { label: 'Other', value: 'Other' }
    ];
  }
  get noteStatusOptions() {
    return [
      { label: 'Unresolved', value: 'Unresolved' },
      { label: 'Resolved',   value: 'Resolved'   }
    ];
  }
  get tierOptions() {
    return [
      { label: 'T1', value: 'T1' },
      { label: 'T2', value: 'T2' },
      { label: 'T3', value: 'T3' }
    ];
  }
  get caseStatusOptions() {
    return [
      { label: 'New',     value: 'New'     },
      { label: 'Working', value: 'Working' },
      { label: 'Closed',  value: 'Closed'  }
    ];
  }
  get saveDisabled() {
    return !this.newNote.trim();
  }
}