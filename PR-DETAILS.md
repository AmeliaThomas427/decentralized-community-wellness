## Overview

Comprehensive smart contract for community wellness coordination featuring mental health support, fitness programs, and wellness education.

## Contract: community-wellness-hub

### Key Features
- Wellness instructor certification and management
- Program creation and enrollment (524 lines)
- Support group facilitation
- Resource sharing platform
- Wellness assessment tracking
- Progress monitoring and completion

### Functions
**Read-Only (9)**: get-instructor, get-program, get-enrollment, get-participant-record, get-support-group, get-group-membership, get-resource, get-assessment, is-instructor-certified

**Public (11)**: register-instructor, certify-instructor, create-program, enroll-in-program, update-progress, complete-program, create-support-group, join-support-group, add-resource, record-assessment, update-program-status, update-group-status

### Data Structures
8 interconnected maps: instructors, wellness-programs, enrollments, participant-records, support-groups, group-memberships, wellness-resources, assessments

## Files Changed
- contracts/community-wellness-hub.clar (new)
- tests/community-wellness-hub.test.ts (new)
- Clarinet.toml (updated)
