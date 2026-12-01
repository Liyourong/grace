## Motivation
Language learners work toward specific goals, such as preparing for a proficiency exam, reviewing mistakes from assignments, or improving a particular grammar skill. Many learning platforms organize practice around predefined curricula, which may not align with learners' own study materials. Learners who prepare their own exercises often switch between question sheets, reference answers, and notes to check their work and track progress. Revisiting the same questions and keeping track of previous mistakes can require additional manual effort, especially when studying in short sessions or switching between devices.

Consider a student preparing for a French exam who wants to review relative pronouns. The student has collected exercises from class and previous mistakes but only has fifteen minutes to study before leaving home. After completing several questions on a laptop, the student wants to continue on a phone later without searching for the last completed question or checking earlier answers again. With Grace, the student can upload a custom quiz, receive immediate feedback, and resume from the saved position on another device. AI-generated exercises and on-demand explanations provide support when the student needs more practice or clarification.

Our team chose this project because it addresses a practical learning problem while exploring how cloud computing can support continuous, personalized learning. By keeping exercises, submitted answers, and progress together in an accessible service, Grace reduces the administrative effort associated with self-directed practice. Learners can spend more time understanding their mistakes and developing their skills rather than managing their study materials and records.

## Objective

Grace aims to deliver a personalized learning service while demonstrating practical cloud computing techniques. The project has five objectives:

1. **Personalized practice:** Support independent learning by allowing authenticated users to upload private, validated JSON quizzes on any subject or generate French practice quizzes with AI.
2. **Immediate feedback:** Provide consistent grading for multiple-choice, translation, and sentence questions, with feedback and optional AI explanations.
3. **Persistent learning progress:** Preserve submitted answers, grading results, practice positions, and study time across sessions and devices, while preventing outdated updates from overwriting newer progress.
4. **Cloud deployment and scalability:** Deploy the containerized application on DigitalOcean Kubernetes and demonstrate request distribution, persistent database storage, and CPU-based application scaling.
5. **Operational reliability:** Establish repeatable deployment and recovery procedures using automated tests, GitHub Actions, health checks, and scheduled PostgreSQL backups to DigitalOcean Spaces.

These objectives are assessed through learner workflows, integration tests, deployment checks, database persistence demonstrations, and recorded scaling experiments.

## Team Information

Grace was developed by a four-member team for ECE1779 — Introduction to Cloud Computing, Fall 2026, at the University of Toronto.

| Full Name | Student Number | Email | Primary Role |
| --- | --- | --- | --- |
| Liyourong Wang | 1007867541 | liyourong.wang@mail.utoronto.ca | System Architecture and Cloud Infrastructure |
| Yiyun Mao | 1007302401 | yiyun.mao@mail.utoronto.ca | Paper Management, Validation, and Database Backups |
| Minwen Chen | 1008029045 | minwen.chen@mail.utoronto.ca | Authentication and Access Control |
| Xinyu Liu | 1012848536 | xinyul.liu@mail.utoronto.ca | Grading, Progress Tracking, and AI Integration |


## Individual Contributions

### Minwen Chen — Authentication and Access Control

Minwen implemented separate registration and password-based login workflows, including input validation, Argon2id password hashing, and database-backed sessions. Minwen integrated SendGrid email verification, requiring a six-digit code before account creation. The work included resend restrictions, the frontend verification workflow, secret-based configuration, and updates to the integration test setup. These contributions established the authentication layer for private paper management and practice operations.

Representative work: [PR #20](https://github.com/Liyourong/grace/pull/20), [PR #32](https://github.com/Liyourong/grace/pull/32).

### Xinyu Liu — Grading, Practice Progress, and AI Explanations

Xinyu implemented Unicode-based answer normalization and deterministic grading for multiple-choice, translation, and sentence questions, preserving original submissions for review. Xinyu fixed incorrect feedback rendering for unanswered questions and integrated AI explanations for saved answers through DigitalOcean Functions, including error handling, retry controls, and outdated response prevention. For cross-device practice, Xinyu introduced revision-based optimistic concurrency control and regression tests using separate sessions to prevent stale writes. Xinyu also improved AI reliability by increasing the Explain timeout from 12 to 30 seconds and adding diagnostic logging. Verification included Rust unit tests, HTTP integration tests, Docker builds, and manual checks of explanation behavior. Xinyu also drafted the project plan and refined proposal documentation.

Representative work: [PR #9](https://github.com/Liyourong/grace/pull/9), [PR #11](https://github.com/Liyourong/grace/pull/11), [PR #22](https://github.com/Liyourong/grace/pull/22), [PR #24](https://github.com/Liyourong/grace/pull/24), [PR #25](https://github.com/Liyourong/grace/pull/25), [PR #33](https://github.com/Liyourong/grace/pull/33), [PR #35](https://github.com/Liyourong/grace/pull/35), [PR #40](https://github.com/Liyourong/grace/pull/40).

### Yiyun Mao — Paper Management, Validation, and Backups

Yiyun implemented server-side validation for uploaded JSON papers, checking question types, required fields, identifiers, and answer definitions before storage. The implementation preserves original question identifiers and provides grading keys internally to the practice module. Yiyun integrated shared normalization into the validator to reject accepted answers that become empty after normalization and added unit and HTTP tests. Yiyun also implemented the daily PostgreSQL backup CronJob and backup and retention scripts, and documented the restore procedure. For the project presentation, Yiyun prepared the remaining presentation sections, including the live demonstration.

Representative work: [PR #21](https://github.com/Liyourong/grace/pull/21), [PR #23](https://github.com/Liyourong/grace/pull/23), [Backup implementation](https://github.com/Liyourong/grace/commit/4bf627788cad57efc3eacb0de5a67784fb3eaa90).

### Liyourong Wang — Architecture, Deployment, and Observability

Liyourong led the system architecture and integration, coordinating shared module interfaces and Kubernetes deployment on DigitalOcean. Liyourong developed the CI/CD pipeline for application image verification, automated deployment, and rollback checks, and led the integration of cluster monitoring and the operations dashboard. This work supported demonstrations of request distribution, resource utilization, and automatic scaling. Liyourong also contributed to AI quiz generation and prepared the introductory section of the project presentation.

Representative work: [PR #8](https://github.com/Liyourong/grace/pull/8), [PR #27](https://github.com/Liyourong/grace/pull/27), [PR #36](https://github.com/Liyourong/grace/pull/36), [PR #39](https://github.com/Liyourong/grace/pull/39).

### Shared Contributions

The team collaborated on learner interface improvements, monitoring, deployment integration, and documentation. Liyourong and Xinyu jointly contributed to AI quiz generation. Representative shared work is documented in [PR #37](https://github.com/Liyourong/grace/pull/37), [PR #38](https://github.com/Liyourong/grace/pull/38), and [PR #39](https://github.com/Liyourong/grace/pull/39).