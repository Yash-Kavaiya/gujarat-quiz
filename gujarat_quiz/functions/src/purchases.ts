// Server-side verification of store purchases.
//
// Google Play: uses the Android Publisher API with the function's service account. In Play
//   Console → Users and permissions, invite that service account
//   (<project-id>@appspot.gserviceaccount.com or the compute default SA) with
//   "View financial data" + "Manage orders and subscriptions".
// App Store: verifies the StoreKit 2 signed transaction (JWS) against Apple's root CA.
//   Put AppleRootCA-G3.cer in functions/certs/ (download from https://www.apple.com/certificateauthority/).

import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { google } from 'googleapis';
import { Environment, SignedDataVerifier } from '@apple/app-store-server-library';
import { defineString } from 'firebase-functions/params';

const ANDROID_PACKAGE = defineString('ANDROID_PACKAGE', { default: 'com.gujaratquiz.gujarat_quiz' });
const IOS_BUNDLE_ID = defineString('IOS_BUNDLE_ID', { default: 'com.gujaratquiz.gujaratQuiz' });
const APPLE_APP_ID = defineString('APPLE_APP_ID', { default: '0' });
const APPLE_ENV = defineString('APPLE_ENV', { default: 'Production' }); // or Sandbox

export interface Verified {
  transactionId: string;
  expiresAt: number | null; // subscriptions only
}

export async function verifyGoogle(productId: string, token: string, subscription: boolean): Promise<Verified> {
  const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
  const api = google.androidpublisher({ version: 'v3', auth });
  const packageName = ANDROID_PACKAGE.value();

  if (subscription) {
    const { data } = await api.purchases.subscriptionsv2.get({ packageName, token });
    const ok = data.subscriptionState === 'SUBSCRIPTION_STATE_ACTIVE' || data.subscriptionState === 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD';
    if (!ok) throw new Error(`subscription state ${data.subscriptionState}`);
    const item = (data.lineItems ?? []).find((l) => l.productId === productId);
    if (!item) throw new Error('product mismatch');
    if (data.acknowledgementState === 'ACKNOWLEDGEMENT_STATE_PENDING') {
      await api.purchases.subscriptions.acknowledge({ packageName, subscriptionId: productId, token, requestBody: {} });
    }
    return { transactionId: item.latestSuccessfulOrderId ?? token, expiresAt: item.expiryTime ? Date.parse(item.expiryTime) : null };
  }

  const { data } = await api.purchases.products.get({ packageName, productId, token });
  if (data.purchaseState !== 0) throw new Error(`purchaseState ${data.purchaseState}`);
  // Consumables are consumed by the app after the server credits them; lifetime Pro is acknowledged here.
  if (data.acknowledgementState === 0) {
    await api.purchases.products.acknowledge({ packageName, productId, token, requestBody: {} });
  }
  return { transactionId: data.orderId ?? token, expiresAt: null };
}

let appleVerifier: SignedDataVerifier | null = null;
function verifier(): SignedDataVerifier {
  if (appleVerifier) return appleVerifier;
  const dir = join(__dirname, '..', 'certs');
  const certs = existsSync(dir) ? readdirSync(dir).filter((f) => f.endsWith('.cer')).map((f) => readFileSync(join(dir, f))) : [];
  if (!certs.length) throw new Error('Apple root certificates missing (functions/certs/*.cer)');
  const env = APPLE_ENV.value() === 'Sandbox' ? Environment.SANDBOX : Environment.PRODUCTION;
  const appId = Number(APPLE_APP_ID.value()) > 0 ? Number(APPLE_APP_ID.value()) : undefined;
  appleVerifier = new SignedDataVerifier(certs, true, env, IOS_BUNDLE_ID.value(), appId);
  return appleVerifier;
}

export async function verifyApple(signedTransaction: string, productId: string): Promise<Verified> {
  const t = await verifier().verifyAndDecodeTransaction(signedTransaction);
  if (t.productId !== productId) throw new Error('product mismatch');
  if (t.revocationDate) throw new Error('revoked');
  if (t.expiresDate && t.expiresDate < Date.now()) throw new Error('expired');
  return { transactionId: t.originalTransactionId && t.expiresDate ? `${t.originalTransactionId}:${t.transactionId}` : t.transactionId!, expiresAt: t.expiresDate ?? null };
}
