// Run: node fix-templates.js
// Requires: Service Account key from Firebase Console

const admin = require('firebase-admin');
const { getAuth } = require('firebase-admin/auth');
const fs = require('fs');
const path = require('path');

// ============================================
// LOAD SERVICE ACCOUNT (download from Firebase Console)
// ============================================
// Firebase Console > Project Settings > Service Accounts > Generate new private key
// Save as: scripts/service-account.json

let serviceAccount;
const keyPath = path.join(__dirname, 'service-account.json');

try {
  if (!fs.existsSync(keyPath)) {
    throw new Error('File not found');
  }
  const fileContent = fs.readFileSync(keyPath, 'utf8');
  console.log('📄 File loaded, length:', fileContent.length);
  serviceAccount = JSON.parse(fileContent);
  console.log('✅ Service account parsed, project_id:', serviceAccount.project_id);
} catch (e) {
  console.error('❌ service-account.json not found or invalid:', e.message);
  console.log('Expected at:', keyPath);
  console.log('1. Go to: https://console.firebase.google.com/project/dhukuti-1e030/settings/serviceaccounts/adminsdk');
  console.log('2. Click "Generate new private key"');
  console.log('3. Save as: scripts/service-account.json');
  process.exit(1);
}

const app = admin.initializeApp({
  credential: admin.cert(serviceAccount),
  projectId: 'dhukuti-1e030'
});

const auth = getAuth(app);

// ============================================
// TEMPLATES TO APPLY
// ============================================
const verificationTemplate = {
  subject: 'Verify your Suvha Investment account',
  html: `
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
  senderName: 'Suvha Investment',
  from: 'noreply@samirbogati.com.np',
  replyTo: 'noreply@samirbogati.com.np'
};

const resetTemplate = {
  subject: 'Reset your Suvha Investment password',
  html: `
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
  senderName: 'Suvha Investment',
  from: 'noreply@samirbogati.com.np',
  replyTo: 'noreply@samirbogati.com.np'
};

async function updateTemplates() {
  try {
    console.log('🔄 Updating email verification template...');
    await auth.updateEmailTemplate(verificationTemplate);
    console.log('✅ Verification template updated');

    console.log('🔄 Updating password reset template...');
    await auth.updatePasswordResetTemplate(resetTemplate);
    console.log('✅ Password reset template updated');

    console.log('\n🎉 DONE! Templates fixed. Test in your app now.');
    console.log('Emails will now use %LINK% placeholder and your custom domain.');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
    if (error.message.includes('PERMISSION_DENIED')) {
      console.log('\n🔐 Permission issue - ensure service account has "Firebase Authentication Admin" role');
    }
  }
}

updateTemplates();