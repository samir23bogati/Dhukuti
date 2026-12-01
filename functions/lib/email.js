"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendPasswordResetEmail = exports.sendVerificationEmail = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const admin = __importStar(require("firebase-admin"));
const resend_1 = require("resend");
admin.initializeApp();
const resend = new resend_1.Resend(process.env.RESEND_API_KEY);
// ============================================
// 1. EMAIL VERIFICATION (auto on user creation)
// ============================================
exports.sendVerificationEmail = functions.auth.user().onCreate(async (user) => {
    if (!user.email)
        return;
    try {
        const actionCodeSettings = {
            url: 'https://dhukuti-1e030.firebaseapp.com/verify-email',
            handleCodeInApp: true,
            android: { packageName: 'com.dhukuti.app', installApp: true, minimumVersion: '21' },
            iOS: { bundleId: 'com.dhukuti.app' }
        };
        const link = await admin.auth().generateEmailVerificationLink(user.email, actionCodeSettings);
        await resend.emails.send({
            from: 'Suvha Investment <noreply@samirbogati.com.np>',
            to: user.email,
            subject: 'Verify your Suvha Investment account',
            html: `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #0B5F4B 0%, #147A5E 100%); padding: 30px; border-radius: 12px 12px 0 0;">
            <h1 style="color: white; margin: 0; font-size: 24px;">Suvha Investment</h1>
          </div>
          <div style="background: #f8fafc; padding: 30px; border-radius: 0 0 12px 12px; border: 1px solid #e2e8f0;">
            <h2 style="color: #1e293b; margin-top: 0;">Welcome, ${user.displayName || 'User'}!</h2>
            <p style="color: #475569; line-height: 1.6;">Thank you for creating an account. Please verify your email to start investing in gold & silver.</p>
            <div style="text-align: center; margin: 30px 0;">
              <a href="${link}" style="background: #0B5F4B; color: white; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: 600; display: inline-block;">Verify Email Address</a>
            </div>
            <p style="color: #94a3b8; font-size: 14px;">Link expires in 24 hours. If you didn't create this account, you can safely ignore this email.</p>
            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 20px 0;">
            <p style="color: #94a3b8; font-size: 12px; margin: 0;">© 2024 Suvha Investment. All rights reserved.</p>
          </div>
        </div>
      `
        });
        console.log(`✅ Verification email sent to ${user.email}`);
    }
    catch (error) {
        console.error('❌ Verification email failed:', error);
    }
});
exports.sendPasswordResetEmail = functions.https.onCall(async (data, context) => {
    const email = data?.email?.toString().trim().toLowerCase();
    if (!email || !email.includes('@')) {
        throw new functions.https.HttpsError('invalid-argument', 'Valid email required');
    }
    return sendPasswordResetEmailInternal(email);
});
async function sendPasswordResetEmailInternal(email) {
    try {
        const userRecord = await admin.auth().getUserByEmail(email).catch(() => null);
        // Always return success (prevents email enumeration)
        if (!userRecord) {
            return { success: true };
        }
        const actionCodeSettings = {
            url: 'https://dhukuti-1e030.firebaseapp.com/reset-password',
            handleCodeInApp: true,
            android: { packageName: 'com.dhukuti.app', installApp: true, minimumVersion: '21' },
            iOS: { bundleId: 'com.dhukuti.app' }
        };
        const link = await admin.auth().generatePasswordResetLink(email, actionCodeSettings);
        await resend.emails.send({
            from: 'Suvha Investment <noreply@samirbogati.com.np>',
            to: email,
            subject: 'Reset your Suvha Investment password',
            html: `
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #0B5F4B 0%, #147A5E 100%); padding: 30px; border-radius: 12px 12px 0 0;">
            <h1 style="color: white; margin: 0; font-size: 24px;">Suvha Investment</h1>
          </div>
          <div style="background: #f8fafc; padding: 30px; border-radius: 0 0 12px 12px; border: 1px solid #e2e8f0;">
            <h2 style="color: #1e293b; margin-top: 0;">Password Reset Request</h2>
            <p style="color: #475569; line-height: 1.6;">You requested a password reset for your account <strong>${email}</strong>.</p>
            <div style="text-align: center; margin: 30px 0;">
              <a href="${link}" style="background: #dc2626; color: white; padding: 14px 28px; border-radius: 8px; text-decoration: none; font-weight: 600; display: inline-block;">Reset Password</a>
            </div>
            <p style="color: #94a3b8; font-size: 14px;">Link expires in 1 hour. If you didn't request this, please ignore this email or contact support.</p>
            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 20px 0;">
            <p style="color: #94a3b8; font-size: 12px; margin: 0;">© 2024 Suvha Investment. All rights reserved.</p>
          </div>
        </div>
      `
        });
        console.log(`✅ Password reset email sent to ${email}`);
        return { success: true };
    }
    catch (error) {
        console.error('❌ Password reset email failed:', error);
        throw new functions.https.HttpsError('internal', 'Failed to send reset email');
    }
}
//# sourceMappingURL=email.js.map