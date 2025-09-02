import CASE_STATUS from "@salesforce/schema/Case.Status";
import { getRecord, getFieldValue, updateRecord } from "lightning/uiRecordApi";
import { api, LightningElement, wire } from 'lwc';
import Id from '@salesforce/user/Id';
import Name from "@salesforce/schema/Account.Name";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class OnCaseOpen extends LightningElement {
    @api recordId;
    componentName = 'OnCaseOpenComponent';
    
    // Get User name
    @wire(getRecord, { recordId: Id, fields: [Name] })
        user({data, error}){
            if (data) {
                this.userName = getFieldValue(data, Name);
            } else if (error) {
                console.error(this.componentName+' - Error: ' + error)
            }
        };

    @wire(getRecord, { recordId: '$recordId', fields: [CASE_STATUS] })
        case({data, error}){
            
            if (data) {
                this.caseStatus = getFieldValue(data, CASE_STATUS);
                if (this.caseStatus === 'New' ) {

                    // update the case status using update record API
                    const fields = {
                        "Id": this.recordId,
                        "Status": 'In Progress',
                        "OwnerId": Id
                    }
                    updateRecord({ fields }).then(() => {
                        this.dispatchEvent(new ShowToastEvent({
                            title: "Record Status updated to In Progress Successfully" + (this.userName ? " and assigned to " + this.userName : ""),
                            variant: "success"
                        }));
                    }).catch(error => {
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: "Error updating record status to Working" ,
                                variant: "error"
                            })
                        )
                    });

                }
            } else if (error) {
                console.error(this.componentName+' - Error: ' + error)
            }
        }; 
}