import { LightningElement } from 'lwc';
import getAuthConfig from '@salesforce/apex/Auth0OAuthController.getAuthConfig';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class DailyLoginButton extends LightningElement {
    handleLoadJwt() {
        getAuthConfig()
            .then(config => {
                // construct the authorize URL
                const authUrl =
                  `${config.authUrlBase}` +
                  `?response_type=code` +
                  `&client_id=${encodeURIComponent(config.clientId)}` +
                  `&redirect_uri=${encodeURIComponent(config.redirectUri)}` +
                  `&scope=${encodeURIComponent('openid email profile')}` +
                  `&audience=${encodeURIComponent(config.audience)}`;

                window.open(authUrl, '_blank');
            })
            .catch(err => {
                console.error('Missing auth config:', err);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title:   'Missing Auth Configuration',
                        message: 'Please check Auth0 metadata setup.',
                        variant: 'error'
                    })
                );
            });
    }
}