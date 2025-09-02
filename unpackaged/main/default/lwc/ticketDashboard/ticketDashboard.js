// ticketDashboard.js
import { LightningElement, track, api,wire } from 'lwc';
import getTicketDashboardData      from '@salesforce/apex/TicketDashboardController.getTicketDashboardData';
import getTicketIntegrationDashboardData      from '@salesforce/apex/TicketDashboardController.getTicketIntegrationDashboardData';
import getCasesByContact           from '@salesforce/apex/TicketDashboardController.getCasesByContact';
import performCardMaintenance      from '@salesforce/apex/TicketDashboardController.performCardMaintenance';
import getNotes               from '@salesforce/apex/TicketDashboardController.getInteractions';
import getCardStatus from '@salesforce/apex/TicketDashboardController.getCardStatus';
import getAuthConfig from '@salesforce/apex/Auth0OAuthController.getAuthConfig';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent }          from 'lightning/platformShowToastEvent';

const SESSION_FIELDS = [ 'MessagingSession.EndUserContactId' ];
const MAX_NOTE_LENGTH = 100;
const MAX_DESC_LENGTH = 100;
const PAGE_SIZE = 5;
export default class TicketDashboard extends LightningElement {

  isLoading = true;
  @api recordId;           // either Contact.Id or MessagingSession.Id
  @api objectApiName;      // “Contact” or “MessagingSession”
  @track contactId;        // the real Contact.Id we’ll drive our Apex calls with
  @track dashboardData = {}; // main dashboard response
  @track dashboardIntegrationData = {}; // Integration dashboard response
  @track relatedCases = [];  // Recent Cases
 @track interactions   = []; 
 @track allInteractions = [];
 @track allCases    = [];
  @track casePage    = 1;
 @track page = 1;
 @track cardTxPage            = 1;  
 @track rewardsPage           = 1;  
 @track recentActivityPage    = 1;  
 @track isModalOpen = false;
  @track modalContent = '';
  @track modalTitle     = '';
  

 @track filterStatus = 'AVAILABLE'; // 'ALL' | 'AVAILABLE' | 'PENDING' | 'COMPLETED';
  // Case-creation fields
  @track status      = 'New';
  @track subject     = '';
  @track description = '';
  @track type        = '';
  @track origin      = 'Phone';
  @track reason      = '';
  @track priority    = '';

  loadAllData() {
    getTicketDashboardData({ contactId: this.contactId })
      .then(r => this.dashboardData = r)
      .catch(console.error);
    getTicketIntegrationDashboardData({ contactId: this.contactId })
       .then(r => {this.dashboardIntegrationData = r; 
      this.isLoading = false;
      })
      .catch(console.error);
  }


  @wire(getRecord, { recordId: '$recordId', fields: SESSION_FIELDS })
  wiredSession({ data }) {
    if (data && this.objectApiName === 'MessagingSession') {
      this.contactId = data.fields.EndUserContactId.value;
      this.loadAllData();
    }
  }
  

  connectedCallback() {
    // 1) Load dashboardData
    this.isLoading = true;
    if (this.objectApiName === 'Contact') {
      this.contactId = this.recordId;
      this.loadAllData();
    }
  }

  get filteredRewards() {
    const all = this.dashboardIntegrationData.rewardsTable || [];
    return all
      .filter(r => r.status && r.status.toUpperCase() === this.filterStatus)
      .map(r => {
        const full    = r.description || '';
        const hasMore = full.length > MAX_DESC_LENGTH;
        return {
          ...r,
          shortDescription: hasMore
            ? full.substring(0, MAX_DESC_LENGTH)
            : full,
          hasMore,
          fullDescription: full
        };
      });
  }

  openModal(evt) {
    // Figure out which data- attribute we clicked on
    if (evt.currentTarget.dataset.notes) {
      this.modalTitle   = 'Interaction Notes';
      this.modalContent = evt.currentTarget.dataset.notes;
    } else if (evt.currentTarget.dataset.description) {
      this.modalTitle   = 'Case Description';
      this.modalContent = evt.currentTarget.dataset.description;
    } else if (evt.currentTarget.dataset.full) {
      this.modalTitle   = 'Reward Description';
      this.modalContent = evt.currentTarget.dataset.full;
    }
    this.isModalOpen = true;
  }

  closeModal() {
    this.isModalOpen  = false;
    this.modalContent = '';
    this.modalTitle   = '';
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

  @wire(getCasesByContact, { contactId: '$contactId' })
wiredCases({ error, data }) {
  if (data) {
    this.allCases = data.map(c => {
      const primaries = [];
      if (c.Primary_Intent_A__c) primaries.push(c.Primary_Intent_A__c);
      if (c.Primary_Intent_B__c) primaries.push(c.Primary_Intent_B__c);
      if (c.Primary_Intent_C__c) primaries.push(c.Primary_Intent_C__c);
      const full       = c.Description || '';
      const hasMore    = full.length > MAX_DESC_LENGTH;
      const shortDesc  = hasMore
        ? full.substring(0, MAX_DESC_LENGTH) + '…'
        : full;
      // also format your CreatedDate just like you do for interactions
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
        intent:             primaries.join(' ; '),
        fullDescription:    c.Description,
        shortDescription:   shortDesc,
        hasMore,
        createdDateTime,
        recordUrl: '/lightning/r/Case/' + c.Id + '/view',
        idLabel:   c.CaseNumber
      };
    });
    this.casePage = 1;
  } else if (error) {
    this.dispatchEvent(new ShowToastEvent({
      title:   'Error loading cases',
      message: error.body?.message || error.message,
      variant: 'error'
    }));
    this.allCases = [];
  }
}
  
  handleLoadJwt() {
  getAuthConfig()
    .then(config => {
      const authUrl = config.authUrlBase
        + '?response_type=code'
        + '&client_id=' + config.clientId
        + '&redirect_uri=' + encodeURIComponent(config.redirectUri)
        + '&scope=' + encodeURIComponent('openid email profile')
        + '&audience=' + encodeURIComponent(config.audience);
      window.open(authUrl, '_blank');
    })
    .catch(err => {
      console.error('Missing auth config:', err);
      this.dispatchEvent(
        new ShowToastEvent({
          title: 'Missing Auth Configuration',
          message: 'Please check Auth0 metadata setup.',
          variant: 'error'
        })
      );
    });
}



  // Called when user clicks 'Load Integrations'
  handleLoadIntegrations() {
    //this.isLoading = true;
    getTicketIntegrationDashboardData({ contactId: this.contactId })
      .then(r => this.dashboardIntegrationData = r)
      .catch(e => {
        this.dashboardIntegrationData = {};
        this.showToast('Error loading integrations: ' + (e.body?.message || e.message), 'error');
      });
  }

 @wire(getNotes, { contactId: '$contactId' })
  wiredNotes({ error, data }) {
    if (data) {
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
      this.page = 1; // reset to first page every time data reloads
    } else if (error) {
      this.dispatchEvent(new ShowToastEvent({
        title:   'Error loading interactions',
        message: error.body?.message || error.message,
        variant: 'error'
      }));
      this.allInteractions = [];
    }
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

  

  // ─── card transactions pagination ─────────────────────
  get totalCardTxPages() {
  const all = this.dashboardIntegrationData.cardTransactions || [];
  return Math.ceil(all.length / PAGE_SIZE) || 1;
}
get pagedCardTransactions() {
  const all = this.dashboardIntegrationData.cardTransactions || [];
  const start = (this.cardTxPage - 1) * PAGE_SIZE;
  return all.slice(start, start + PAGE_SIZE);
}
get isFirstCardTxPage() {
  return this.cardTxPage === 1;
}
get isLastCardTxPage() {
  return this.cardTxPage === this.totalCardTxPages;
}
prevCardTxPage() {
  if (!this.isFirstCardTxPage) this.cardTxPage--;
}
nextCardTxPage() {
  if (!this.isLastCardTxPage) this.cardTxPage++;
}

// ── REWARDS PAGINATION ──
@track rewardsPage = 1;
get totalRewardsPages() {
  const all = this.filteredRewards;
  return Math.ceil(all.length / PAGE_SIZE) || 1;
}
get pagedRewards() {
  const all = this.filteredRewards;
  const start = (this.rewardsPage - 1) * PAGE_SIZE;
  return all.slice(start, start + PAGE_SIZE);
}
get isFirstRewardsPage() {
  return this.rewardsPage === 1;
}
get isLastRewardsPage() {
  return this.rewardsPage === this.totalRewardsPages;
}
prevRewardsPage() {
  if (!this.isFirstRewardsPage) this.rewardsPage--;
}
nextRewardsPage() {
  if (!this.isLastRewardsPage) this.rewardsPage++;
}

// ── RECENT REWARDS ACTIVITY PAGINATION ──
@track recentRewardsPage = 1;
get totalRecentRewardsPages() {
  const all = this.dashboardIntegrationData.recentRewards || [];
  return Math.ceil(all.length / PAGE_SIZE) || 1;
}
get pagedRecentRewards() {
  const all = this.dashboardIntegrationData.recentRewards || [];
  const start = (this.recentRewardsPage - 1) * PAGE_SIZE;
  return all.slice(start, start + PAGE_SIZE);
}
get isFirstRecentRewardsPage() {
  return this.recentRewardsPage === 1;
}
get isLastRecentRewardsPage() {
  return this.recentRewardsPage === this.totalRecentRewardsPages;
}
prevRecentRewardsPage() {
  if (!this.isFirstRecentRewardsPage) this.recentRewardsPage--;
}
nextRecentRewardsPage() {
  if (!this.isLastRecentRewardsPage) this.recentRewardsPage++;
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
      contactId:  this.contactId,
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
  @track activateLast4 = '';
  @track isFrozen = false;
  @track showFreezeModal = false;
  @track cardStatus = '';
  @track checkingStatus = false;

  // ─── UI LABELS ───────────────────────────────
  get disableActivate() {
    return this.activateLast4.length !== 4;
  }

  get freezeLabel() {
    return this.isFrozen ? 'Unfreeze Card' : 'Freeze Card';
  }

  // ─── INPUT HANDLERS ─────────────────────────
  handleActivateInput(evt) {
    this.activateLast4 = evt.detail.value.replace(/\D/g, '').slice(0, 4);
  }

  // ─── CARD STATUS LOGIC ──────────────────────
  checkCardStatus() {
    this.checkingStatus = true;
    getCardStatus({ contactId: this.contactId })
      .then(status => {
        this.cardStatus = status;
        this.isFrozen = (status && status.toLowerCase() === 'freeze');
      })
      .catch(error => {
        this.cardStatus = '';
        this.showToast('Failed to get card status', 'error');
      })
      .finally(() => {
        this.checkingStatus = false;
      });
  }

  // ─── ACTIVATE CARD ──────────────────────────
  confirmActivate() {
    performCardMaintenance({
      contactId: this.contactId,
      actionType: 'Activate',
      reason: this.activateLast4,
      memo: ''
    })
      .then(result => {
        if (result === true) {
          this.showToast('Card activated successfully', 'success');
        } else {
          this.showToast('Activation failed', 'error');
        }
      })
      .catch(() => {
        this.showToast('Activation failed', 'error');
      });
  }

  // ─── FREEZE / UNFREEZE CARD ────────────────
  openFreezeModal() {
    this.showFreezeModal = true;
  }

  closeFreezeModal() {
    this.showFreezeModal = false;
  }

  confirmFreezeToggle() {
    const action = this.isFrozen ? 'Unfreeze' : 'Freeze';
    performCardMaintenance({
      contactId: this.contactId,
      actionType: action,
      reason: '',
      memo: ''
    })
      .then(result => {
        if (result === true) {
          this.isFrozen = !this.isFrozen;
          this.showToast(`${action} successful`, 'success');
        } else {
          this.showToast(`${action} failed`, 'error');
        }
      })
      .catch(() => {
        this.showToast(`${action} failed`, 'error');
      })
      .finally(() => {
        this.closeFreezeModal();
      });
  }

  // ─── TOAST HELPER ───────────────────────────
  showToast(message, variant) {
    this.dispatchEvent(
      new ShowToastEvent({
        title: '',
        message,
        variant
      })
    );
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

  
}