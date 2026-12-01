#!/bin/bash
# Deploy Firestore Indexes for Dhukuti/Suvha Investment
# Run this script after Firebase CLI is installed and authenticated

set -e

echo "🚀 Deploying Firestore Indexes..."

# Check if firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found. Installing..."
    npm install -g firebase-tools
fi

# Check if user is logged in
if ! firebase projects:list &> /dev/null; then
    echo "🔐 Please login to Firebase first:"
    firebase login
fi

# Get project ID from firebase.json or prompt
PROJECT_ID=$(cat firebase.json 2>/dev/null | grep -o '"project"[[:space:]]*:[[:space:]]*"[^"]*"' | cut -d'"' -f4)

if [ -z "$PROJECT_ID" ]; then
    echo "📋 Available projects:"
    firebase projects:list
    echo ""
    read -p "Enter your Firebase Project ID: " PROJECT_ID
fi

echo "📦 Deploying indexes to project: $PROJECT_ID"

# Deploy indexes
firebase deploy --only firestore:indexes --project "$PROJECT_ID"

echo "✅ Indexes deployed successfully!"
echo ""
echo "📝 Note: Index creation may take a few minutes to complete."
echo "   You can monitor progress in Firebase Console:"
echo "   https://console.firebase.google.com/project/$PROJECT_ID/firestore/indexes"