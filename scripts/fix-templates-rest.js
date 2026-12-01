// Run: node fix-templates-rest.js
// Uses REST API directly to update Firebase Auth email templates

const fs = require('fs');
const path = require('path');
const { google } = require('googleapis');
const https = require('https');

// Load service account
const keyPath = path.join(__dirname, 'service-account.json');
const serviceAccount = JSON.parse(fs.readFileSync(keyPath, 'utf8'));

console.log('📄 Service account loaded:', serviceAccount.project_id);

// Get access token using googleapis
async function getAccessToken() {
  const auth = new google.auth.GoogleAuth({
    credentials: serviceAccount,
    scopes: ['https://www.googleapis.com/auth/firebase', 'https://www.googleapis.com/auth/cloud-platform'],
  });
  const client = await auth.getClient();
  const token = await client.getAccessToken();
  return token.token;
}

// Update template via REST API
async function updateConfig(token, configData) {
  const projectId = serviceAccount.project_id;
  const postData = JSON.stringify(configData);
  
  return new Promise((resolve, reject) => {
    const req = https.request({
      hostname: 'identitytoolkit.googleapis.com',
      path: `/admin/v2/projects/${projectId}/config`,
      method: 'PATCH',
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(postData),
      },
    }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          resolve(JSON.parse(data));
        } else {
          reject(new Error(`HTTP ${res.statusCode}: ${data}`));
        }
      });
    });
    
    req.on('error', reject);
    req.write(postData);
    req.end();
  });
}

async function main() {
  try {
    console.log('🔐 Getting access token...');
    const token = await getAccessToken();
    console.log('✅ Access token obtained');

    // First, get current config
    console.log('\n📥 Fetching current config...');
    const auth = new google.auth.GoogleAuth({
      credentials: serviceAccount,
      scopes: ['https://www.googleapis.com/auth/firebase', 'https://www.googleapis.com/auth/cloud-platform'],
    });
    const client = await auth.getClient();
    const accessToken = (await client.getAccessToken()).token;

    const projectId = serviceAccount.project_id;
    
    // Get current config
    const currentConfig = await new Promise((resolve, reject) => {
      https.request({
        hostname: 'identitytoolkit.googleapis.com',
        path: `/admin/v2/projects/${projectId}/config`,
        method: 'GET',
        headers: { 'Authorization': `Bearer ${accessToken}` },
      }, (res) => {
        let data = '';
        res.on('data', chunk => data += chunk);
        res.on('end', () => {
          if (res.statusCode >= 200 && res.statusCode < 300) {
            resolve(JSON.parse(data));
          } else {
            reject(new Error(`HTTP ${res.statusCode}: ${data}`));
          }
        });
      }).on('error', reject).end();
    });

    // Update the email templates in the config
    currentConfig.notification.sendEmail.verifyEmailTemplate = {
      senderLocalPart: "noreply",
      subject: "Verify your Suvha Investment account",
      senderDisplayName: "Suvha Investment",
      body: `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #0B5F4B 0%, #147A5E 100%); padding: 30px; border-radius: 12px 12px 0 0;">
            <h1 style="color: white; margin: 0; font-size: 24px;">Suvha Investment</h1>
          </div>
          <div style="background: #f8fafc; padding: 30px; border-radius: 0 0 12px 12px; border: 1px solid #e2e8f0;">
            <h2 style="color: #1e293b; margin-top: 0;">Welcome, %DISPLAY_NAME%!</h2>
            <p style="color: #475569; line-height: 1.6;">Thank you for creating an account. Please verify your email to start investing in gold & silver.</p>
            <div style="text-align: center; margin: 30px 0;">
              <a href="%LINK%" style="background: #0B5F4B; color: white; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: 600; display: inline-block;">Verify Email Address</a>
            </div>
            <p style="color: #94a3b8; font-size: 14px;">Link expires in 24 hours. If you didn't create this account, you can safely ignore this email.</p>
            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 20px 0;">
            <p style="color: #94a3b8; font-size: 12px; margin: 0;">© 2024 Suvha Investment. All rights reserved.</p>
          </div>
        </div>
      `,
      bodyFormat: "HTML",
      replyTo: "noreply@samirbogati.com.np"
    };

    currentConfig.notification.sendEmail.resetPasswordTemplate = {
      senderLocalPart: "noreply",
      subject: "Reset your Suvha Investment password",
      senderDisplayName: "Suvha Investment",
      body: `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #0B5F4B 0%, #147A5E 100%); padding: 30px; border-radius: 12px 12px 0 0;">
            <h1 style="color: white; margin: 0; font-size: 24px;">Suvha Investment</h1>
          </div>
          <div style="background: #f8fafc; padding: 30px; border-radius: 0 0 12px 12px; border: 1px solid #e2e8f0;">
            <h2 style="color: #1e293b; margin-top: 0;">Password Reset Request</h2>
            <p style="color: #475569; line-height: 1.6;">You requested a password reset for your account <strong>%EMAIL%</strong>.</p>
            <div style="text-align: center; margin: 30px 0;">
              <a href="%LINK%" style="background: #dc2626; color: white; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: 600; display: inline-block;">Reset Password</a>
            </div>
            <p style="color: #94a3b8; font-size: 14px;">Link expires in 1 hour. If you didn't request this, please ignore this email or contact support.</p>
            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 20px 0;">
            <p style="color: #94a3b8; font-size: 12px; margin: 0;">© 2024 Suvha Investment. All rights reserved.</p>
          </div>
        </div>
      `,
      bodyFormat: "HTML",
      replyTo: "noreply@samirbogati.com.np"
    };

    // Update config
    console.log('\n🔄 Updating email templates...');
    await updateConfig(accessToken, currentConfig);
    console.log('✅ Email templates updated successfully!');

    console.log('\n🎉 DONE! Templates fixed. Test in your app now.');
    console.log('Emails will now use %LINK% placeholder and your custom domain.');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
    if (error.message.includes('PERMISSION_DENIED') || error.message.includes('403')) {
      console.log('\n🔐 Permission issue - ensure service account has "Firebase Authentication Admin" role');
    }
    process.exit(1);
  }
}

async function updateConfig(token, configData) {
  const projectId = serviceAccount.project_id;
  const postData = JSON.stringify(configData);
  
  return new Promise((resolve, reject) => {
    const req = https.request({
      hostname: 'identitytoolkit.googleapis.com',
      path: `/admin/v2/projects/${projectId}/config`,
      method: 'PATCH',
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(postData),
      },
    }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          resolve(JSON.parse(data));
        } else {
          reject(new Error(`HTTP ${res.statusCode}: ${data}`));
        }
      });
    });
    
    req.on('error', reject);
    req.write(postData);
    req.end();
  });
}

main();