# Language Switcher UI Location Guide

## Visual Map of the Drawer

```
┌─────────────────────────────────┐
│                                 │
│     DAILY CHIT MANAGER          │
│                                 │
├─────────────────────────────────┤
│                                 │
│  👤 Profile Header              │
│  └─ Datti Satyanarayana         │
│     +91 9866245956              │
│                                 │
├─────────────────────────────────┤
│                                 │
│ 📋 QUICK OPERATIONS             │
│ ├─ ➕ Quick Add Payment          │
│ └─ ➕ Quick Add Loan             │
│                                 │
│ 🌐 GOOGLE SHEETS                │
│ ├─ 🔑 Google Sign In            │
│ ├─ 💾 Google Backup             │
│ ├─ ⬇️  Google Sync              │
│ ├─ ⚙️  Check for Updates        │
│ └─ 🌍 Language  ← CLICK HERE    │
│                                 │
└─────────────────────────────────┘
```

## Language Selection Dialog

When you tap the "Language" option, a dialog appears:

```
┌──────────────────────────────────┐
│                                  │
│    Select Language               │
│                                  │
├──────────────────────────────────┤
│                                  │
│  ◉ English                       │
│  ○ Telugu                        │
│                                  │
│  [OK / CLOSE]                    │
│                                  │
└──────────────────────────────────┘
```

## Language Change Workflow

```
1. Tap Hamburger Menu (☰)
         ↓
2. Scroll Down to "Language"
         ↓
3. Tap "Language" Button (🌍)
         ↓
4. Dialog Appears with Radio Options
         ↓
5. Select English or Telugu
         ↓
6. Dialog Closes
         ↓
7. Entire App UI Updates Instantly
         ↓
8. Language Preference Saved
         ↓
9. Close App
         ↓
10. Reopen App → Same Language Loads
```

## Before and After Screenshots (Conceptual)

### ENGLISH VERSION
```
Drawer
├─ QUICK OPERATIONS
│  ├─ Quick Add Payment
│  └─ Quick Add Loan
├─ GOOGLE SHEETS
│  ├─ Google Sign In
│  ├─ Google Backup
│  ├─ Google Sync
│  ├─ Check for Updates
│  └─ Language
```

### TELUGU VERSION (తెలుగు)
```
Drawer
├─ త్వరిత కార్యకలాపాలు
│  ├─ త్వరిత చెల్లింపు జోడించండి
│  └─ త్వరిత రుణం జోడించండి
├─ గూగుల్ షీట్‌లు
│  ├─ గూగుల్‌కు సైన్ ఇన్ చేయండి
│  ├─ గూగుల్ బ్యాకప్
│  ├─ గూగుల్ సింక్
│  ├─ అప్‌డేట్‌ల కోసం తనిఖీ చేయండి
│  └─ భాష
```

## Bottom Navigation Bar Language Change

### ENGLISH
```
Dashboard | Collections | Members | Risk
```

### TELUGU
```
డాష్‌బోర్డ్ | కలెక్షన్‌లు | సభ్యులు | ఝుమ్మ
```

## App Title Change

### Top AppBar

**English:**
```
Daily Chit Manager
Dashboard
```

**Telugu:**
```
రోజువారీ చిట్ మేనేజర్
డాష్‌బోర్డ్
```

---

## Key Points to Remember

✅ **Location:** Drawer → Google Sheets Section (last item after "Check for Updates")

✅ **Icon:** Language/Globe icon (🌍) in purple color

✅ **Behavior:** Clicking opens a dialog with radio buttons

✅ **Speed:** Change applies instantly to all screens

✅ **Persistence:** Selection is saved and restored on app restart

✅ **Coverage:** All UI text, menus, and messages are translated

---

## Testing the Feature

### Quick Test Sequence
1. Launch app
2. Open drawer
3. Scroll to bottom → Find "Language" option
4. Tap it
5. Select "Telugu" (or "English" if already Telugu)
6. See all UI text change immediately
7. Close app
8. Reopen app
9. Verify language is still in your selected choice

### Expected Result
All of the following should change:
- Drawer menu items ✓
- Button labels ✓
- Screen titles ✓
- Error messages ✓
- Success messages ✓
- Bottom navigation tabs ✓
