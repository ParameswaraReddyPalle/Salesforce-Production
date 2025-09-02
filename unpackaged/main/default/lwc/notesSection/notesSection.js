import { LightningElement, api, track, wire } from 'lwc';
import getLatestVoiceCallId            from '@salesforce/apex/TicketDashboardController.getLatestVoiceCallId';
import saveVoiceCallIntents           from '@salesforce/apex/TicketDashboardController.saveVoiceCallIntents';
import getCasesForRecentVoiceCall      from '@salesforce/apex/TicketDashboardController.getCasesForRecentVoiceCall';
import getCasesForRecentMessagingSession    from '@salesforce/apex/TicketDashboardController.getCasesForRecentMessagingSession';
import createCase                      from '@salesforce/apex/TicketDashboardController.createCase';
import createCaseFromSession                from '@salesforce/apex/TicketDashboardController.createCaseFromSession'; // for MessagingSession
import saveMessagingSessionIntents   from '@salesforce/apex/TicketDashboardController.saveMessagingSessionIntents';
import { ShowToastEvent }              from 'lightning/platformShowToastEvent';
import { refreshApex }                 from '@salesforce/apex';

export default class NotesSection extends LightningElement {
  @api recordId;
  @api objectApiName;

  // ─── NOTES TAB STATE ───────────────────
  @track noteText          = '';
  @track notePrimaryA      = '';
  @track notePrimaryB      = '';
  @track notePrimaryC      = '';
  @track noteSecondaryA    = '';
  @track noteSecondaryB    = '';
  @track noteSecondaryC    = '';
  @track showSecondaryChainNote = false;
  isLoading = false;

  @track callResolution       = '';
@track sessionResolution    = '';


  @track voiceCallId;
  

get isVoiceCallPage() {
  return this.objectApiName === 'Contact';
}
get isMessagingSessionPage() {
  return this.objectApiName === 'MessagingSession';
}
  

connectedCallback() {
    // only care on Contact pages
    if (this.objectApiName === 'Contact' && this.recordId) {
      getLatestVoiceCallId({ contactId: this.recordId })
        .then(id => {
          this.voiceCallId = id;
        })
        .catch(err => {
          this._showToast('Error loading call', err.body?.message || err.message, 'error');
        });
    }
  }

  get parentId() {
    return this.objectApiName === 'Contact'
           ? this.voiceCallId
           : this.recordId;
  }
  get isSaveDisabled() {
    return !this.parentId;
  }

  // ── Note picklist options ─────────────────
  get notePrimaryOptions() {
  return [
    { label: '--None--', value: '' },
    { label: 'Account & Settings',                       value: 'Account & Settings'                       },
    { label: 'Card & Collateral',                         value: 'Card & Collateral'                         },
    { label: 'Transactions',                              value: 'Transactions'                              },
    { label: 'Rewards, Benefits, & Program Questions',    value: 'Rewards, Benefits, & Program Questions'    },
    { label: 'IVR (Phone Tree)',                          value: 'IVR (Phone Tree)'                          },
    { label: 'Other',                                     value: 'Other'                                     }
  ];
}
  get noteSecondaryOptions() {
    switch (this.notePrimaryA) {
      case 'Account & Settings':
      return [
        { label: '--None--', value: '' },
        { label: 'Logging In & Account Preferences', value: 'Logging In & Account Preferences' },
        { label: 'Device Compatibility & Setup',      value: 'Device Compatibility & Setup'      },
        { label: 'Data Collection & Usage',           value: 'Data Collection & Usage'           },
        { label: 'Other',                             value: 'Other'                             }
      ];
    case 'Card & Collateral':
      return [
        { label: '--None--', value: '' },
        { label: 'Card Activation',               value: 'Card Activation'               },
        { label: 'Card Activation Issue',         value: 'Card Activation Issue'         },
        { label: 'General Card Questions',        value: 'General Card Questions'        },
        { label: 'Card Replacement',              value: 'Card Replacement'              },
        { label: 'Card Mistake',                  value: 'Card Mistake'                  },
        { label: 'Lost / Stolen / Never Arrived', value: 'Lost / Stolen / Never Arrived' },
        { label: 'Print / Digital',               value: 'Print / Digital'               },
        { label: 'Other',                         value: 'Other'                         }
      ];
    case 'Transactions':
      return [
        { label: '--None--', value: '' },
        { label: 'General Transaction Questions', value: 'General Transaction Questions' },
        { label: 'Alcohol / Tobacco / Firearms',  value: 'Alcohol / Tobacco / Firearms'  },
        { label: 'Transaction Concerns',          value: 'Transaction Concerns'          },
        { label: 'Refund / Credit Requested',    value: 'Refund / Credit Requested'    },
        { label: 'Other',                         value: 'Other'                         }
      ];
    case 'Rewards, Benefits, & Program Questions':
      return [
        { label: '--None--', value: '' },
        { label: 'Program Overview',  value: 'Program Overview'  },
        { label: 'Earning Rewards',   value: 'Earning Rewards'   },
        { label: 'Benefits Usage',    value: 'Benefits Usage'    },
        { label: 'Other',             value: 'Other'             }
      ];
    case 'IVR (Phone Tree)':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Issue',        value: 'Routing Issue'        },
        { label: 'Language Issue',       value: 'Language Issue'       },
        { label: 'Authentication Issue', value: 'Authentication Issue' },
        { label: 'Ordering',             value: 'Ordering'             },
        { label: 'Balance Issue',        value: 'Balance Issue'        },
        { label: 'Other Issue',          value: 'Other Issue'          }
      ];
    default:
      return [{ label: '--None--', value: '' }];
    }
  }

  get noteSecondaryBOptions() {
    switch (this.noteSecondaryA) {
      case 'Account & Settings':
      return [
        { label: '--None--', value: '' },
        { label: 'Logging In & Account Preferences', value: 'Logging In & Account Preferences' },
        { label: 'Device Compatibility & Setup',      value: 'Device Compatibility & Setup'      },
        { label: 'Data Collection & Usage',           value: 'Data Collection & Usage'           },
        { label: 'Other',                             value: 'Other'                             }
      ];
    case 'Card & Collateral':
      return [
        { label: '--None--', value: '' },
        { label: 'Card Activation',               value: 'Card Activation'               },
        { label: 'Card Activation Issue',         value: 'Card Activation Issue'         },
        { label: 'General Card Questions',        value: 'General Card Questions'        },
        { label: 'Card Replacement',              value: 'Card Replacement'              },
        { label: 'Card Mistake',                  value: 'Card Mistake'                  },
        { label: 'Lost / Stolen / Never Arrived', value: 'Lost / Stolen / Never Arrived' },
        { label: 'Print / Digital',               value: 'Print / Digital'               },
        { label: 'Other',                         value: 'Other'                         }
      ];
    case 'Transactions':
      return [
        { label: '--None--', value: '' },
        { label: 'General Transaction Questions', value: 'General Transaction Questions' },
        { label: 'Alcohol / Tobacco / Firearms',  value: 'Alcohol / Tobacco / Firearms'  },
        { label: 'Transaction Concerns',          value: 'Transaction Concerns'          },
        { label: 'Refund / Credit Requested',    value: 'Refund / Credit Requested'    },
        { label: 'Other',                         value: 'Other'                         }
      ];
    case 'Rewards, Benefits, & Program Questions':
      return [
        { label: '--None--', value: '' },
        { label: 'Program Overview',  value: 'Program Overview'  },
        { label: 'Earning Rewards',   value: 'Earning Rewards'   },
        { label: 'Benefits Usage',    value: 'Benefits Usage'    },
        { label: 'Other',             value: 'Other'             }
      ];
    case 'IVR (Phone Tree)':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Issue',        value: 'Routing Issue'        },
        { label: 'Language Issue',       value: 'Language Issue'       },
        { label: 'Authentication Issue', value: 'Authentication Issue' },
        { label: 'Ordering',             value: 'Ordering'             },
        { label: 'Balance Issue',        value: 'Balance Issue'        },
        { label: 'Other Issue',          value: 'Other Issue'          }
      ];
    default:
      return [{ label: '--None--', value: '' }];
    }
  }
  get noteTertiaryOptions() {
    switch (this.notePrimaryB) {
      // Account & Settings group
    case 'Logging In & Account Preferences':
    case 'Device Compatibility & Setup':
    case 'Data Collection & Usage':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // Rewards & Program group
    case 'Program Overview':
    case 'Earning Rewards':
    case 'Benefits Usage':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // Card Replacement tertiary
    case 'Card Replacement':
      return [
        { label: '--None--',     value: ''           },
        { label: 'Inquiry',      value: 'Inquiry'    },
        { label: 'Unsuccessful', value: 'Unsuccessful'},
        { label: 'Status',       value: 'Status'     }
      ];

    // Print / Digital tertiary
    case 'Print / Digital':
      return [
        { label: '--None--',         value: ''              },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // IVR “Ordering” tertiary
    case 'Ordering':
      return [
        { label: '--None--',         value: ''              },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // everything else has no C-level
    default:
      return [{ label: '--None--', value: '' }];
    }
  }

  get noteSecondaryCOptions() {
    const exempt = ['Other','Lost / Never Arrived','Stolen / Suspected Fraud','Program Overview'];
  if (!this.noteSecondaryB || exempt.includes(this.noteSecondaryB)) {
    return [{ label: '--None--', value: '' }];
  }
    switch (this.noteSecondaryB) {
      // Account & Settings group
    case 'Logging In & Account Preferences':
    case 'Device Compatibility & Setup':
    case 'Data Collection & Usage':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // Rewards & Program group
    case 'Program Overview':
    case 'Earning Rewards':
    case 'Benefits Usage':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // Card Replacement tertiary
    case 'Card Replacement':
      return [
        { label: '--None--',     value: ''           },
        { label: 'Inquiry',      value: 'Inquiry'    },
        { label: 'Unsuccessful', value: 'Unsuccessful'},
        { label: 'Status',       value: 'Status'     }
      ];

    // Print / Digital tertiary
    case 'Print / Digital':
      return [
        { label: '--None--',         value: ''              },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // IVR “Ordering” tertiary
    case 'Ordering':
      return [
        { label: '--None--',         value: ''              },
        { label: 'General Questions', value: 'General Questions' },
        { label: 'Concerns',          value: 'Concerns'          }
      ];

    // everything else has no C-level
    default:
      return [{ label: '--None--', value: '' }];
    }
  }

  // ── Note show/hide guards ─────────────────
  get noteShowPrimaryB()   { return !!this.notePrimaryA && this.notePrimaryA !== 'Other'; }
  get noteShowPrimaryC()   {
    const exempt = [
    'Other',
    'Card Activation',
    'Card Activation Issue',
    'General Card Questions',
    'Card Mistake',
    'Lost / Stolen / Never Arrived',
    'General Transaction Questions',
    'Alcohol / Tobacco / Firearms',
    'Transaction Concerns',
    'Refund / Credit Requested',
    'Routing Issue',
    'Language Issue',
    'Authentication Issue',
    'Balance Issue',
    'Other Issue'
  ];
    return !!this.notePrimaryB && !exempt.includes(this.notePrimaryB);
  }
  get noteShowSecondaryB() { 
    // only once user has clicked “Add Intent”
    return this.showSecondaryChainNote && !!this.noteSecondaryA && this.noteSecondaryA !== 'Other';
  }
  get noteShowSecondaryC() {
    const exempt = [
    'Other',
    'Card Activation',
    'Card Activation Issue',
    'General Card Questions',
    'Card Mistake',
    'Lost / Never Arrived',
    'General Transaction Questions',
    'Alcohol / Tobacco / Firearms',
    'Transaction Concerns',
    'Refund / Credit Requested',
    'Routing Issue',
    'Language Issue',
    'Authentication Issue',
    'Balance Issue',
    'Other Issue'
  ];
    return this.showSecondaryChainNote 
        && !!this.noteSecondaryB 
        && !exempt.includes(this.noteSecondaryB);
  }
  // ── Note handlers ─────────────────────────
  // ── Note handlers ───────────────────────
  handleNoteTextChange(e)            { this.noteText = e.detail.value; }
  handleNotePrimaryAChange(e) {
    this.notePrimaryA   = e.detail.value;
    this.notePrimaryB   = '';
    this.notePrimaryC   = '';
    // reset secondary chain whenever A changes
    this.showSecondaryChainNote = false;
    this.noteSecondaryA = this.noteSecondaryB = this.noteSecondaryC = '';
  }
  handleNotePrimaryBChange(e)        { this.notePrimaryB = e.detail.value; this.notePrimaryC = ''; }
  handleNotePrimaryCChange(e)        { this.notePrimaryC = e.detail.value; }

  // when Add Intent button is clicked
  handleAddSecondaryNote() {
    this.showSecondaryChainNote = true;
  }

  handleNoteSecondaryAChange(e)      { this.noteSecondaryA = e.detail.value; this.noteSecondaryB = this.noteSecondaryC = ''; }
  handleNoteSecondaryBChange(e)      { this.noteSecondaryB = e.detail.value; this.noteSecondaryC = ''; }
  handleNoteSecondaryCChange(e)      { this.noteSecondaryC = e.detail.value; }
  // ── Save Note with front-end validation ─
  saveNote() {
    if (this.isVoiceCallPage && !this.callResolution) {
  // mirrors Primary A check
  const cb = this.template.querySelector('[data-id="callDisp"]');
  cb && cb.reportValidity();
  this._showToast('Validation', 'Please select a Call Disposition', 'error');
  return;
}
if (this.isMessagingSessionPage && !this.sessionResolution) {
  const cb = this.template.querySelector('[data-id="chatDisp"]');
  cb && cb.reportValidity();
  this._showToast('Validation', 'Please select a Chat Disposition', 'error');
  return;
}

    if (!this.parentId) {
      this._showToast('No Parent','Cannot save—no parent record found','error');
      return;
    }
    if (!this.notePrimaryA) {
      this._showToast('Validation','Please select Primary A','error');
      return;
    }

    const payload = {
      notes:      this.noteText,
      primaryA:   this.notePrimaryA,
      primaryB:   this.notePrimaryB,
      primaryC:   this.notePrimaryC,
      secondaryA: this.noteSecondaryA,
      secondaryB: this.noteSecondaryB,
      secondaryC: this.noteSecondaryC,
      callResolution:   this.callResolution,      // ⬅ new
      sessionResolution:this.sessionResolution 
    };

    if (this.objectApiName === 'Contact') {
      saveVoiceCallIntents({ contactId: this.recordId, ...payload })
        .then(() => this._showToast('Saved','VoiceCall updated','success'))
        .catch(e => this._showToast('Error', e.body?.message||e.message,'error'));
    } else {
      saveMessagingSessionIntents({ sessionId: this.recordId, ...payload })
        .then(() => this._showToast('Saved','MessagingSession updated','success'))
        .catch(e => this._showToast('Error', e.body?.message||e.message,'error'));
    }
  }

  _showToast(title, message, variant='info') {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
  }


get callResolutionOptions() {
  return [
    { label: 'Resolved – Info Provided',    value: 'Resolved – Info Provided' },
    { label: 'Escalated to Tier 2',         value: 'Escalated to Tier 2' },
    { label: 'Call Disconnected / No Answer', value: 'Call Disconnected / No Answer' }, // ← fix
    { label: 'Voicemail',                   value: 'Voicemail' },
    { label: 'Caller Answered But Had to Disconnect', value: 'Caller Answered But Had to Disconnect' },
    { label: 'Unable To LVM',               value: 'Unable To LVM' },
    { label: 'Transferred',                 value: 'Transferred' },
    { label: 'Role-Play',                   value: 'Role-Play' },
    { label: 'Escalated AND Transferred',   value: 'Escalated AND Transferred' }
  ];
}

get sessionResolutionOptions() {
  return [
    { label: 'Resolved – Info Provided',    value: 'Resolved – Info Provided' },
    { label: 'Escalated to Tier 2',         value: 'Escalated to Tier 2' },
    { label: 'Call Disconnected / No Answer', value: 'Call Disconnected / No Answer' }, // ← fix
    { label: 'Voicemail',                   value: 'Voicemail' },
    { label: 'Caller Answered But Had to Disconnect', value: 'Caller Answered But Had to Disconnect' },
    { label: 'Unable To LVM',               value: 'Unable To LVM' },
    { label: 'Transferred',                 value: 'Transferred' },
    { label: 'Role-Play',                   value: 'Role-Play' },
    { label: 'Escalated AND Transferred',   value: 'Escalated AND Transferred' }
  ];
}
handleCallResolutionChange(e) {
  this.callResolution = e.detail.value;
}
handleSessionResolutionChange(e) {
  this.sessionResolution = e.detail.value;
}



  // ─── CASES TAB STATE ──────────────────────
  @track showCaseForm    = false;
  @track caseDescription = '';
  @track casePrimaryA    = '';
  @track casePrimaryB    = '';
  @track casePrimaryC    = '';
  @track caseSecondaryA  = '';
  @track caseSecondaryB  = '';
  @track caseSecondaryC  = '';
  @track caseFlags       = [];
  @track caseTier        = '';
  @track caseStatus      = '';
  @track showSecondaryChain = false;

  @track createdCases   = [];
  createdCasesResult;
  // ─── Voice-Call Cases (Contact page) ─────────────────
  @wire(getCasesForRecentVoiceCall, { callId: '$voiceCallId' })
wiredVoiceCallCases(res) {
  if (this.objectApiName !== 'Contact' || !this.voiceCallId) return;
  this._processCases(res);
}
@wire(getCasesForRecentMessagingSession, { sessionId: '$recordId' })
wiredSessionCases(res) {
  if (this.objectApiName !== 'MessagingSession') return;
  this._processCases(res);
}

_processCases(result) {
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
    this._showToast('Error loading cases', error.body?.message, 'error');
  }
}


  // ── Case picklist options ──────────────────
  // ── Primary A ─────────────────────────────────────────────────────────
get casePrimaryOptions() {
  return [
    { label: '--None--', value: '' },
    { label: 'Account & Settings',                  value: 'Account & Settings'                  },
    { label: 'Card & Collateral',                   value: 'Card & Collateral'                   },
    { label: 'Transactions',                        value: 'Transactions'                        },
    { label: 'Rewards, Benefits & Program Questions',value: 'Rewards, Benefits & Program Questions'},
    { label: 'IVR (Phone Tree)',                    value: 'IVR (Phone Tree)'                    },
    { label: 'Salesforce Issue',                    value: 'Salesforce Issue'                    },
    { label: 'Other',                               value: 'Other'                               }
  ];
}

// ── Secondary B (depending on Primary A) ───────────────────────────────
get caseSecondaryOptions() {
  switch (this.casePrimaryA) {
    case 'Account & Settings':
      return [
        { label: '--None--', value: '' },
        { label: 'User Unable to Log In',            value: 'User Unable to Log In'            },
        { label: 'Caller Refused Identification',    value: 'Caller Refused Identification'    },
        { label: 'Device Compatibility & Setup Issue',value: 'Device Compatibility & Setup Issue'},
        { label: 'Data Collection & Usage Concern',  value: 'Data Collection & Usage Concern'  },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Card & Collateral':
      return [
        { label: '--None--', value: '' },
        { label: 'Lost / Stolen / Never Arrived',    value: 'Lost / Stolen / Never Arrived'    },
        { label: 'Card Mistake',                     value: 'Card Mistake'                     },
        { label: 'Activation Issue',                 value: 'Activation Issue'                 },
        { label: 'Print / Digital Mistake',          value: 'Print / Digital Mistake'          },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Transactions':
      return [
        { label: '--None--', value: '' },
        { label: 'Transaction Issue',                value: 'Transaction Issue'                },
        { label: 'Alcohol / Tobacco / Firearms',     value: 'Alcohol / Tobacco / Firearms'     },
        { label: 'Refund / Credit Requested',       value: 'Refund / Credit Requested'       },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Rewards, Benefits & Program Questions':
      return [
        { label: '--None--', value: '' },
        { label: 'Concern With General Program',    value: 'Concern With General Program'    },
        { label: 'Earning Rewards',                 value: 'Earning Rewards'                 },
        { label: 'Benefits Usage Issue',            value: 'Benefits Usage Issue'            },
        { label: 'Other Issue',                     value: 'Other Issue'                     }
      ];
    case 'IVR (Phone Tree)':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Issue',                   value: 'Routing Issue'                   },
        { label: 'Language Issue',                  value: 'Language Issue'                  },
        { label: 'Authentication Issue',            value: 'Authentication Issue'            },
        { label: 'Ordering Issue',                  value: 'Ordering Issue'                  },
        { label: 'Balance Issue',                   value: 'Balance Issue'                   },
        { label: 'Other Issue',                     value: 'Other Issue'                     }
      ];
    case 'Salesforce Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Error Message',                   value: 'Error Message'                   },
        { label: 'Button Grayed Out',               value: 'Button Grayed Out'               },
        { label: 'Screen / Tab Display Issue',      value: 'Screen / Tab Display Issue'      },
        { label: 'Omni-Channel Slow',               value: 'Omni-Channel Slow'               },
        { label: 'Omni-Channel Not Working',        value: 'Omni-Channel Not Working'        },
        { label: 'Transfer Issue',                  value: 'Transfer Issue'                  },
        { label: 'Authentication Button Issue',     value: 'Authentication Button Issue'     }
      ];
    default:
      return [{ label: '--None--', value: '' }];
  }
}

// ── Secondary B → Secondary C (when you click “Add Intent”) ───────────
get caseSecondaryBOptions() {
  // exactly the same switch as caseSecondaryOptions, but keyed
  // off this.caseSecondaryA instead of this.casePrimaryA
  switch (this.caseSecondaryA) {
    case 'Account & Settings':
      return [
        { label: '--None--', value: '' },
        { label: 'User Unable to Log In',            value: 'User Unable to Log In'            },
        { label: 'Caller Refused Identification',    value: 'Caller Refused Identification'    },
        { label: 'Device Compatibility & Setup Issue',value: 'Device Compatibility & Setup Issue'},
        { label: 'Data Collection & Usage Concern',  value: 'Data Collection & Usage Concern'  },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Card & Collateral':
      return [
        { label: '--None--', value: '' },
        { label: 'Lost / Stolen / Never Arrived',    value: 'Lost / Stolen / Never Arrived'    },
        { label: 'Card Mistake',                     value: 'Card Mistake'                     },
        { label: 'Activation Issue',                 value: 'Activation Issue'                 },
        { label: 'Print / Digital Mistake',          value: 'Print / Digital Mistake'          },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Transactions':
      return [
        { label: '--None--', value: '' },
        { label: 'Transaction Issue',                value: 'Transaction Issue'                },
        { label: 'Alcohol / Tobacco / Firearms',     value: 'Alcohol / Tobacco / Firearms'     },
        { label: 'Refund / Credit Requested',       value: 'Refund / Credit Requested'       },
        { label: 'Other Issue',                      value: 'Other Issue'                      }
      ];
    case 'Rewards, Benefits & Program Questions':
      return [
        { label: '--None--', value: '' },
        { label: 'Concern With General Program',    value: 'Concern With General Program'    },
        { label: 'Earning Rewards',                 value: 'Earning Rewards'                 },
        { label: 'Benefits Usage Issue',            value: 'Benefits Usage Issue'            },
        { label: 'Other Issue',                     value: 'Other Issue'                     }
      ];
    case 'IVR (Phone Tree)':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Issue',                   value: 'Routing Issue'                   },
        { label: 'Language Issue',                  value: 'Language Issue'                  },
        { label: 'Authentication Issue',            value: 'Authentication Issue'            },
        { label: 'Ordering Issue',                  value: 'Ordering Issue'                  },
        { label: 'Balance Issue',                   value: 'Balance Issue'                   },
        { label: 'Other Issue',                     value: 'Other Issue'                     }
      ];
    case 'Salesforce Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Error Message',                   value: 'Error Message'                   },
        { label: 'Button Grayed Out',               value: 'Button Grayed Out'               },
        { label: 'Screen / Tab Display Issue',      value: 'Screen / Tab Display Issue'      },
        { label: 'Omni-Channel Slow',               value: 'Omni-Channel Slow'               },
        { label: 'Omni-Channel Not Working',        value: 'Omni-Channel Not Working'        },
        { label: 'Transfer Issue',                  value: 'Transfer Issue'                  },
        { label: 'Authentication Button Issue',     value: 'Authentication Button Issue'     }
      ];
    default:
      return [{ label: '--None--', value: '' }];
  }
}

// ── Tertiary C (depending on Primary B) ─────────────────────────────────
get caseTertiaryOptions() {
  switch (this.casePrimaryB) {
    case 'Lost / Stolen / Never Arrived':
      return [
        { label: '--None--', value: '' },
        { label: 'Freeze & Replacement Requested',     value: 'Freeze & Replacement Requested'     },
        { label: 'Freeze & Replacement Unsuccessful',  value: 'Freeze & Replacement Unsuccessful'  },
        { label: 'Other',                              value: 'Other'                              }
      ];
    case 'Card Mistake':
      return [
        { label: '--None--', value: '' },
        { label: 'Ineligible Card Received',           value: 'Ineligible Card Received'           },
        { label: 'Wrong Card (for Program) Received',  value: 'Wrong Card (for Program) Received'  },
        { label: 'Someone Else’s Card Received',       value: 'Someone Else’s Card Received'       },
        { label: 'Other',                              value: 'Other'                              }
      ];
    case 'Print / Digital Mistake':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions',                  value: 'General Questions'                  },
        { label: 'Concerns',                           value: 'Concerns'                           }
      ];
    case 'Transaction Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Eligible Item Error',                value: 'Eligible Item Error'                },
        { label: 'In-Network Retailer Error',          value: 'In-Network Retailer Error'          },
        { label: 'Available Funds Not Accepted',       value: 'Available Funds Not Accepted'       },
        { label: 'Card Declined',                      value: 'Card Declined'                      }
      ];
    case 'Concern With General Program':
    case 'Earning Rewards':
    case 'Benefits Usage Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'System / Tech Glitch',               value: 'System / Tech Glitch'               },
        { label: 'Rewards Expired',                    value: 'Rewards Expired'                    },
        { label: 'Other Issue',                        value: 'Other Issue'                        }
      ];
    case 'Routing Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Failed',                     value: 'Routing Failed'                     },
        { label: 'Unexpected Result',                  value: 'Unexpected Result'                  }
      ];
    case 'Ordering Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Order Status',                       value: 'Order Status'                       },
        { label: 'Order Issue',                        value: 'Order Issue'                        },
        { label: 'Other',                              value: 'Other'                              }
      ];
    default:
      return [{ label: '--None--', value: '' }];
  }
}

// ── Secondary B → Tertiary C ────────────────────────────────────────────
get caseSecondaryCOptions() {
  // same logic as caseTertiaryOptions but keyed on this.caseSecondaryB
  switch (this.caseSecondaryB) {
    case 'Lost / Stolen / Never Arrived':
      return [
        { label: '--None--', value: '' },
        { label: 'Freeze & Replacement Requested',     value: 'Freeze & Replacement Requested'     },
        { label: 'Freeze & Replacement Unsuccessful',  value: 'Freeze & Replacement Unsuccessful'  },
        { label: 'Other',                              value: 'Other'                              }
      ];
    case 'Card Mistake':
      return [
        { label: '--None--', value: '' },
        { label: 'Ineligible Card Received',           value: 'Ineligible Card Received'           },
        { label: 'Wrong Card (for Program) Received',  value: 'Wrong Card (for Program) Received'  },
        { label: 'Someone Else’s Card Received',       value: 'Someone Else’s Card Received'       },
        { label: 'Other',                              value: 'Other'                              }
      ];
    case 'Print / Digital Mistake':
      return [
        { label: '--None--', value: '' },
        { label: 'General Questions',                  value: 'General Questions'                  },
        { label: 'Concerns',                           value: 'Concerns'                           }
      ];
    case 'Transaction Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Eligible Item Error',                value: 'Eligible Item Error'                },
        { label: 'In-Network Retailer Error',          value: 'In-Network Retailer Error'          },
        { label: 'Available Funds Not Accepted',       value: 'Available Funds Not Accepted'       },
        { label: 'Card Declined',                      value: 'Card Declined'                      }
      ];
    case 'Concern With General Program':
    case 'Earning Rewards':
    case 'Benefits Usage Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'System / Tech Glitch',               value: 'System / Tech Glitch'               },
        { label: 'Rewards Expired',                    value: 'Rewards Expired'                    },
        { label: 'Other Issue',                        value: 'Other Issue'                        }
      ];
    case 'Routing Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Routing Failed',                     value: 'Routing Failed'                     },
        { label: 'Unexpected Result',                  value: 'Unexpected Result'                  }
      ];
    case 'Ordering Issue':
      return [
        { label: '--None--', value: '' },
        { label: 'Order Status',                       value: 'Order Status'                       },
        { label: 'Order Issue',                        value: 'Order Issue'                        },
        { label: 'Other',                              value: 'Other'                              }
      ];
    default:
      return [{ label: '--None--', value: '' }];
  }
}

  // ── Case show/hide guards ─────────────────
  get caseShowPrimaryB() {
    return !!this.casePrimaryA && this.casePrimaryA !== 'Other';
  }
  get caseShowPrimaryC() {
    const exempt = ['User Unable to Log In',
  'Caller Refused Identification',
  'Device Compatibility & Setup Issue',
  'Data Collection & Usage Concern',
  'Other Issue',

  // Card & Collateral
  'Activation Issue',
  'Print / Digital Mistake',
  'Other Issue',

  // Transactions
  'Alcohol / Tobacco / Firearms',
  'Refund / Credit Requested',
  'Other Issue',

  // Rewards, Benefits & Program Questions
  'Concern With General Program',

  // IVR (Phone Tree)
  'Language Issue',
  'Authentication Issue',
  'Balance Issue',
  'Other Issue',

  // Salesforce Issue (no tertiary under any of these)
  'Error Message',
  'Button Grayed Out',
  'Screen / Tab Display Issue',
  'Omni-Channel Slow',
  'Omni-Channel Not Working',
  'Transfer Issue',
  'Authentication Button Issue'];
    return !!this.casePrimaryB && !exempt.includes(this.casePrimaryB);
  }
  get caseShowSecondaryB() { return this.showSecondaryChain && !!this.caseSecondaryA && this.caseSecondaryA !== 'Other'; }
  get caseShowSecondaryC() {
    const exempt = ['User Unable to Log In',
  'Caller Refused Identification',
  'Device Compatibility & Setup Issue',
  'Data Collection & Usage Concern',
  'Other Issue',

  // Card & Collateral
  'Activation Issue',
  'Other Issue',

  // Transactions
  'Alcohol / Tobacco / Firearms',
  'Refund / Credit Requested',
  'Other Issue',

  // Rewards, Benefits & Program Questions
  'Other Issue',

  // IVR (Phone Tree)
  'Language Issue',
  'Authentication Issue',
  'Balance Issue',
  'Other Issue',

  // Salesforce Issue (no tertiary under any of these)
  'Error Message',
  'Button Grayed Out',
  'Screen / Tab Display Issue',
  'Omni-Channel Slow',
  'Omni-Channel Not Working',
  'Transfer Issue',
  'Authentication Button Issue'];
    return this.showSecondaryChain && !!this.caseSecondaryB && !exempt.includes(this.caseSecondaryB);
  }

  // ── Case handlers ─────────────────────────
  get caseFlagOptions() {
    return [
      { label: 'Agent Suspects Fraud', value: 'Agent Suspects Fraud' },
      { label: 'Member Is Elevated',    value: 'Member Is Elevated'    },
      { label: 'Repeat Issue',          value: 'Repeat Issue'          },
      { label: 'System Glitch',         value: 'System Glitch'         },
      { label: 'Agency Complaint',      value: 'Agency Complaint'      },
      { label: 'Service Request',      value: 'Service Request'      },
      { label: 'Official Grievance/Escalation',      value: 'Official Grievance/Escalation'      }
    ];
  }
  toggleCaseForm() {
    this.showCaseForm = !this.showCaseForm;
    if (!this.showCaseForm) {
      this.showSecondaryChain = false;
      this._resetCaseForm();
    }
  }

  handleCaseFieldChange(e) {
    this[e.target.name] = e.detail.value;
  }
  handleCasePrimaryAChange(e) {
    this.casePrimaryA    = e.detail.value;
    this.casePrimaryB    = '';
    this.casePrimaryC    = '';
    this.caseSecondaryA  = '';
    this.caseSecondaryB  = '';
    this.caseSecondaryC  = '';
    this.showSecondaryChain = false;
  }
  handleCasePrimaryBChange(e) {
    this.casePrimaryB = e.detail.value;
    this.casePrimaryC = '';
  }
  handleCasePrimaryCChange(e) {
    this.casePrimaryC = e.detail.value;
  }
  handleAddSecondary() {
    this.showSecondaryChain = true;
  }
  handleCaseSecondaryAChange(e) {
    this.caseSecondaryA = e.detail.value;
    this.caseSecondaryB = '';
    this.caseSecondaryC = '';
  }
  handleCaseSecondaryBChange(e) {
    this.caseSecondaryB = e.detail.value;
    this.caseSecondaryC = '';
  }
  handleCaseSecondaryCChange(e) {
    this.caseSecondaryC = e.detail.value;
  }

  handleSubmitCase() {
    // front-end validation
    this.isLoading = true;
    if (!this.casePrimaryA) {
      this._showToast('Validation Error','Please fill Primary Intent A','error');
      this.isLoading = false;
      return;
    }
    if (this.caseShowPrimaryB && !this.casePrimaryB) {
      this._showToast('Validation Error','Please fill Primary Intent B','error');
      this.isLoading = false;
      return;
    }
    if (this.caseShowPrimaryC && !this.casePrimaryC) {
      this._showToast('Validation Error','Please fill Primary Intent C','error');
      this.isLoading = false;
      return;
    }
    if (this.caseShowSecondaryB && !this.caseSecondaryB) {
      this._showToast('Validation Error','Please fill Secondary Intent B','error');
      this.isLoading = false;
      return;
    }
    if (this.caseShowSecondaryC && !this.caseSecondaryC) {
      this._showToast('Validation Error','Please fill Secondary Intent C','error');
      this.isLoading = false;
      return;
    }

    // build semicolon-delimited string
    const intents = [
      this.casePrimaryA,
      this.casePrimaryB,
      this.casePrimaryC,
      this.caseSecondaryA,
      this.caseSecondaryB,
      this.caseSecondaryC
    ].filter(v => v).join(';');

    const payload = {
    description: this.caseDescription,
    tier:        this.caseTier,
    status:      this.caseStatus,
    primaryA:    this.casePrimaryA,
    primaryB:    this.casePrimaryB,
    primaryC:    this.casePrimaryC,
    secondaryA:  this.caseSecondaryA,
    secondaryB:  this.caseSecondaryB,
    secondaryC:  this.caseSecondaryC,
    flags:       this.caseFlags.join(';')
  };

  // branch by object type
  let action;
  if (this.objectApiName === 'Contact') {
    action = createCase({
      contactId:   this.recordId,
      voiceCallId: this.voiceCallId,
      ...payload
    });
  } else {
    action = createCaseFromSession({
      sessionId: this.recordId,
      ...payload
    });
  }

  action
    .then(() => refreshApex(this.createdCasesResult))
    .then(() => {
      this._showToast('Success','Case created','success');
      this._resetCaseForm();
    })
    .catch(error => {
      const msg = this._extractApexError(error);
      this._showToast('Error creating case', msg, 'error');
    });
  }

  // ─── Helpers ─────────────────────────────
  _showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant, mode: 'sticky' }));
  }
  _extractApexError(error) {
    let msg = error.body?.pageErrors?.[0]?.message;
    if (!msg) {
      const fieldErrs = error.body?.fieldErrors;
      if (fieldErrs) {
        msg = Object.values(fieldErrs).flat().map(fe=>fe.message).join('\n');
      }
    }
    return msg || error.body?.message || error.message;
  }
  _resetCaseForm() {
    this.caseDescription = '';
    this.casePrimaryA    = '';
    this.casePrimaryB    = '';
    this.casePrimaryC    = '';
    this.caseSecondaryA  = '';
    this.caseSecondaryB  = '';
    this.caseSecondaryC  = '';
    this.caseFlags       = [];
    this.caseTier        = '';
    this.caseStatus      = '';
    this.showCaseForm    = false;
    this.isLoading       = false;
  }
}