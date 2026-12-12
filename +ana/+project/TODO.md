# TODO — Project lifecycle

- [ ] Prevent closing a project while it is in use.
- [ ] Implement a project-specific usage registry:
  - Applications and other objects that depend on the active project must register as users of the project and unregister when they no longer require it.
  - Closing the project (including closing it implicitly when switching projects) must be refused as long as registered users remain.
  - Report which users prevent the project from being closed.
  - Ensure registrations are released on destruction and when initialization fails, so that stale registrations cannot prevent closing a project.
  - Alternatively, a mechanism for propagating project changes to registered applications might be envisaged, preferably allowing applications to acknowledge or veto the change.
- [ ] Integrate the configuration dialog with the usage registry. While editing project-specific configuration, the dialog must register as a user of the project, even though it is not itself a project application. Release the registration when the dialog is closed or ceases to reference the project.

The registry should track actual dependencies on the project, not merely the existence of MATLAB handles to project-related objects. The API and ownership mechanism remain to be decided.
