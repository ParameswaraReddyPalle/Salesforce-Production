// ticketDashboard.js
import { LightningElement, track, api,wire } from 'lwc';
import getTicketDashboardData      from '@salesforce/apex/TicketDashboardController.getTicketDashboardData';
import getTicketIntegrationDashboardData      from '@salesforce/apex/TicketDashboardController.getTicketIntegrationDashboardData';
import getCasesByContact           from '@salesforce/apex/TicketDashboardController.getCasesByContact';
import createCase                  from '@salesforce/apex/TicketDashboardController.createCase';
import performCardMaintenance      from '@salesforce/apex/TicketDashboardController.performCardMaintenance';
import getNotes               from '@salesforce/apex/TicketDashboardController.getInteractions';
import getContactId from '@salesforce/apex/CreateCaseHelper.getContactId';
import { ShowToastEvent }          from 'lightning/platformShowToastEvent';
const MAX_NOTE_LENGTH = 100;
const MAX_DESC_LENGTH = 100;
const PAGE_SIZE = 5;
export default class TicketDashboard extends LightningElement {
  @api recordId;            // Contact Id
  @track dashboardData = {}; // main dashboard response
  @track dashboardIntegrationData = {}; // Integration dashboard response
  @track relatedCases = [];  // Recent Cases
 @track interactions   = []; 
 @track allInteractions = [];
 @track allCases    = [];
  @track casePage    = 1;
 @track page = 1;
 @track isModalOpen = false;
  @track modalContent = '';

 @track filterStatus = 'AVAILABLE'; // 'ALL' | 'AVAILABLE' | 'PENDING' | 'COMPLETED';
  // Case-creation fields
  @track status      = 'New';
  @track subject     = '';
  @track description = '';
  @track type        = '';
  @track origin      = 'Phone';
  @track reason      = '';
  @track priority    = '';
  @api contactId;

    @wire(getContactId, { recordId: '$recordId' })
    wiredContact({ error, data }) {
        if (data) {
            this.contactId = data;
            this.loadDashboardData();
           // this.loadRelatedCases();
           
          
            this.loadInteractions();
            this.loadNotes();
            this.loadCases();
        } else if (error) {
            console.error('Error fetching contact from custom field', error);
        }
    }
   loadDashboardData(){
     getTicketDashboardData({ contactId: this.contactId })
      .then(r => this.dashboardData = r)
      .catch(e => console.error(e));

   }
   loadInteractions(){
       getTicketIntegrationDashboardData({ contactId: this.contactId })
      .then(r => this.dashboardIntegrationData = r)
      .catch(e => console.error(e));
   }
  loadRelatedCases(){
    
  }
  connectedCallback() {
    // 1) Load dashboardData
   
    
 
  }

  handleSuccess() {
    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Saved',
        message: 'Your preferences have been updated.',
        variant: 'success'
      })
    );
  }
  handleError(e) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: 'Error saving preferences',
        message: e.body?.message || e.message,
        variant: 'error'
      })
    );
  }

loadCases() {
    if (!this.contactId) return;

    getCasesByContact({ contactId: this.contactId })
      .then(data => {
        this.allCases = data.map(c => {
          const full       = c.Description || '';
          const hasMore    = full.length > MAX_DESC_LENGTH;
          const shortDesc  = hasMore
            ? full.substring(0, MAX_DESC_LENGTH) + '…'
            : full;
          const dt = new Date(c.CreatedDate);
          const createdDateTime = dt.toLocaleString('en-US', {
            month:   'numeric',
            day:     'numeric',
            year:    'numeric',
            hour:    'numeric',
            minute:  'numeric',
            hour12:  true
          });

          return {
            ...c,
            intent:             c.Intent__c,
            fullDescription:    c.Description,
            shortDescription:   shortDesc,
            hasMore,
            createdDateTime,
            recordUrl: '/lightning/r/Case/' + c.Id + '/view',
            idLabel:   c.CaseNumber
          };
        });
        this.casePage = 1;
      })
      .catch(error => {
        this.allCases = [];
        this.dispatchEvent(new ShowToastEvent({
          title:   'Error loading cases',
          message: error.body?.message || error.message,
          variant: 'error'
        }));
      });
  }

   loadNotes() {
    if (!this.contactId) return;

    getNotes({ contactId: this.contactId })
      .then(data => {
        this.allInteractions = data.map(n => {
          const full       = n.notes || '';
          const hasMore    = full.length > MAX_NOTE_LENGTH;
          const shortNotes = hasMore
            ? full.substring(0, MAX_NOTE_LENGTH) + '…'
            : full;
          return {
            ...n,
            hasMore,
            shortNotes,
            fullNotes: full
          };
        });
        this.page = 1; // reset pagination
      })
      .catch(error => {
        this.allInteractions = [];
        this.dispatchEvent(
          new ShowToastEvent({
            title:   'Error loading interactions',
            message: error.body?.message || error.message,
            variant: 'error'
          })
        );
      });
  }

  get totalCasePages() {
  return Math.ceil(this.allCases.length / PAGE_SIZE) || 1;
}
get isFirstCasePage() {
  return this.casePage === 1;
}
get isLastCasePage() {
  return this.casePage === this.totalCasePages;
}
get pagedCases() {
  const start = (this.casePage - 1) * PAGE_SIZE;
  return this.allCases.slice(start, start + PAGE_SIZE);
}
prevCasePage() {
  if (this.casePage > 1) this.casePage--;
}
nextCasePage() {
  if (this.casePage < this.totalCasePages) this.casePage++;
}

  get totalPages() { 
  return Math.ceil(this.allInteractions.length / PAGE_SIZE) || 1;
}
  get isFirstPage() {
  return this.page === 1;
}
get isLastPage() {
  return this.page === this.totalPages;
}

  prevPage() {
    if (this.page > 1) {
      this.page -= 1;
    }
  }
  nextPage() {
    if (this.page < this.totalPages) {
      this.page += 1;
    }
  }

  // derive just the slice we want to show
  get pagedInteractions() {
    const start = (this.page - 1) * PAGE_SIZE;
    return this.allInteractions.slice(start, start + PAGE_SIZE);
  }
  get totalPages() {
    return Math.ceil(this.allInteractions.length / PAGE_SIZE) || 1;
  }

  prevPage() {
    if (this.page > 1) this.page--;
  }
  nextPage() {
    if (this.page < this.totalPages) this.page++;
  }

  openModal(evt) {
  this.modalContent = evt.currentTarget.dataset.notes;
  this.isModalOpen  = true;
}

openCaseModal(evt) {
  this.modalContent = evt.currentTarget.dataset.description;
  this.isModalOpen  = true;
}


  closeModal() {
    this.isModalOpen = false;
    this.modalContent = '';
  }

  // --- FILTERED REWARDS GETTER ---
  get filteredRewards() {
    const all = this.dashboardIntegrationData.rewardsTable || [];
    return all.filter(r => r.status && r.status.toUpperCase() === this.filterStatus);
  }

  // VARIANT GETTERS
  get availableVariant() {
    return this.filterStatus === 'AVAILABLE' ? 'brand' : 'neutral';
  }
  get pendingVariant() {
    return this.filterStatus === 'IN_PROGRESS' ? 'brand' : 'neutral';
  }
  get completedVariant() {
    return this.filterStatus === 'COMPLETED' ? 'brand' : 'neutral';
  }

  // HANDLERS
  showAvailableRewards() {
    this.filterStatus = 'AVAILABLE';
  }
  showPendingRewards() {
    this.filterStatus = 'IN_PROGRESS';
  }
  showCompletedRewards() {
    this.filterStatus = 'COMPLETED';
  }


  // === CASE CREATION ===
  get statusOptions() {
    return [
      { label: 'New',     value: 'New'     },
      { label: 'Working', value: 'Working' },
      { label: 'Closed',  value: 'Closed'  }
    ];
  }
  get typeOptions() {
    return [
      { label: '--None--', value: ''        },
      { label: 'Question',  value: 'Question' },
      { label: 'Problem',   value: 'Problem'  }
    ];
  }
  get originOptions() {
    return [
      { label: 'Phone', value: 'Phone' },
      { label: 'Email', value: 'Email' },
      { label: 'Web',   value: 'Web'   }
    ];
  }
  get reasonOptions() {
    return [
      { label: '--None--',       value: ''            },
      { label: 'Installation',   value: 'Installation' },
      { label: 'Usage',          value: 'Usage'       }
    ];
  }
  get priorityOptions() {
    return [
      { label: 'Low',    value: 'Low'    },
      { label: 'Medium', value: 'Medium' },
      { label: 'High',   value: 'High'   }
    ];
  }

  handleCaseFieldChange(evt) {
    this[evt.target.name] = evt.target.value;
  }

  handleCreateCase() {
    createCase({
      contactId:   this.recordId,
      subject:     this.subject,
      description: this.description,
      status:      this.status,
      type:        this.type,
      origin:      this.origin,
      reason:      this.reason,
      priority:    this.priority
    })
    .then(id => {
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Case Created',
          message: `Case ${id} created`,
          variant: 'success'
        })
      );
      // optionally refresh relatedCases
    })
    .catch(error => {
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Error creating case',
          message: error.body?.message || error.message,
          variant: 'error'
        })
      );
    });
  }
  // ─── Replace Card ───────────────────────────────
  @track replaceOptions = [
    { label: "I've lost it",               value: "Lost"    },
    { label: "It's been stolen",           value: "Stolen"  },
    { label: "It's damaged / not working", value: "Damaged" }
  ];
  @track replaceReason = '';
  // button enabled as soon as a reason is chosen
  get disableReplaceSubmit() {
    return !this.replaceReason;
  }

  handleReplaceReasonChange(evt) {
    this.replaceReason = evt.detail.value;
  }

  handleReplaceSubmit() {
    performCardMaintenance({
      contactId:  this.recordId,
      actionType: 'Replace',
      reason:     this.replaceReason,
      memo:       ''             // no notes any more
    })
    .then(() => {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Replacement Requested',
        message: `Your ${this.replaceReason.toLowerCase()} card replacement is in process.`,
        variant: 'success'
      }));
      this.replaceReason = '';
    })
    .catch(error => {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Error',
        message: error.body?.message || error.message,
        variant: 'error'
      }));
    });
  }

  // Activate state
  @track activateLast4  = '';
  get disableActivate() {
    return this.activateLast4.length !== 4;
  }
  handleActivateInput(evt) {
    this.activateLast4 = evt.detail.value.replace(/\D/g,'').slice(0,4);
  }
  confirmActivate() {
    performCardMaintenance({
      contactId: this.recordId,
      actionType: 'Activate',
      reason: this.activateLast4,
      memo: ''
    })
    .then(() => { /*…*/ })
    .catch(() => { /*…*/ });
  }

  // Freeze state
  @track isFrozen       = false;
  @track showFreezeModal = false;
  get freezeLabel() {
    return this.isFrozen ? 'Unfreeze Card' : 'Freeze Card';
  }
  openFreezeModal() {
    this.showFreezeModal = true;
  }
  closeFreezeModal() {
    this.showFreezeModal = false;
  }
  confirmFreezeToggle() {
    const action = this.isFrozen ? 'Unfreeze' : 'Freeze';
    performCardMaintenance({
      contactId: this.recordId,
      actionType: action,
      reason: '',
      memo: ''
    })
    .then(() => {
      this.isFrozen = !this.isFrozen;
    })
    .catch(() => { /*…*/ })
    .finally(() => this.closeFreezeModal());
  }
 
}