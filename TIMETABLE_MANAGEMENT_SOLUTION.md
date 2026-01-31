# Timetable Management System - Complete Solution

## Problem Statement

The current system allows multiple timetable file uploads but lacks:
1. **Friendly naming** - Files have generic names like "timetable_scaled_1000217696_17..."
2. **Active timetable tracking** - No way to know which timetable is used for notifications
3. **Multiple timetable management** - Can't switch between different timetables
4. **Proper navigation flow** - Unclear routing between upload → convert → save

## Solution Architecture

### 1. **TimetableInstance Model** (`lib/data/models/timetable_instance.dart`)
- Links file uploads to saved timetables
- Stores friendly name, source file info, status (active/archived/draft)
- Tracks lecture count and timestamps
- Only ONE timetable can be active at a time

### 2. **TimetableInstanceRepository** (`lib/data/repositories/timetable_instance_repository.dart`)
- CRUD operations for timetable instances
- Get/set active timetable
- Link lectures to timetable instances
- Update lecture counts

### 3. **TimetableInstanceViewModel** (`lib/viewmodels/timetable_instance_viewmodel.dart`)
- Business logic for timetable management
- Create/update/delete timetables
- Switch active timetable
- Load and refresh data

### 4. **Updated Lecture Model**
- Added `timetableInstanceId` field to link lectures to timetables
- Lectures now belong to a specific timetable instance

## Workflow

### **Upload Flow:**
1. User uploads file → `TimetableFileModel` created
2. User taps "Scan Automatically (AI)" → Gemini processes image
3. **NEW:** Prompt user for friendly name (e.g., "Fall 2024", "Semester 1")
4. Create `TimetableInstance` with name and source file info
5. User reviews and confirms → Lectures saved with `timetableInstanceId`
6. Timetable marked as `active` (deactivates previous active one)

### **Management Flow:**
1. User can view all timetables in management screen
2. See which one is active (for notifications)
3. Switch active timetable
4. Rename timetables
5. Delete timetables (with option to delete associated lectures)

### **Notification Flow:**
1. Only lectures from **active timetable** trigger notifications
2. When switching active timetable, old notifications cleared, new ones scheduled

## Implementation Steps

### Step 1: Generate Isar Code
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### Step 2: Update Confirmation Screen
- When saving lectures, create/update `TimetableInstance`
- Link all saved lectures to the timetable instance
- Set as active if it's a new timetable

### Step 3: Create Naming Dialog
- Show dialog when converting timetable
- Allow user to enter friendly name
- Suggest name based on date or file name

### Step 4: Create Management Screen
- List all timetables with status indicators
- Show active timetable prominently
- Allow switching, renaming, deleting

### Step 5: Update Notification Service
- Filter lectures by active timetable
- Reschedule when active timetable changes

## UI Components Needed

1. **TimetableNameDialog** - Prompt for friendly name
2. **TimetableManagementScreen** - View/manage all timetables
3. **ActiveTimetableIndicator** - Show current active timetable
4. **TimetableCard** - Display timetable with actions

## Benefits

✅ **Clear Organization** - Each timetable has a meaningful name
✅ **Active Tracking** - Know which timetable is in use
✅ **Multiple Timetables** - Support for different semesters/terms
✅ **Better UX** - Clear navigation and management
✅ **Notification Control** - Only active timetable sends notifications
✅ **Data Integrity** - Lectures linked to their source timetable

## Next Steps

1. Run `flutter pub run build_runner build` to generate Isar code
2. Implement naming dialog in confirmation flow
3. Create timetable management screen
4. Update notification service to use active timetable
5. Add UI indicators for active timetable throughout app
