# Changelog

## 3.5.0

### Upgrading
Syn 3.5 nodes don't sync with nodes running Syn 3.4 or earlier. A cluster that runs both versions behaves as two
separate clusters, and the same name can be registered once on each side. See
[Upgrading to 3.5 from an earlier version](README.md#upgrading-to-35-from-an-earlier-version) in the README.

A 3.5 node logs a warning with the event `incompatible_version` for every message it gets from a node running another
version.

### Fixed
* After a net split in which some nodes still saw each other, a name could stay missing on one node while every other
  node had it ([#96](https://github.com/ostinelli/syn/issues/96), [#92](https://github.com/ostinelli/syn/issues/92)).
  Every node keeps the registrations that each of the other nodes sent it. When the process it shows for a name goes
  away, for any reason, it shows the next one.
* An unregistration that arrived late could remove a more recent registration of the same name made on another node.
  A node only applies what comes from the node that runs the process.
* A registration or a group join called for a process on another node could be undone by an older snapshot of that
  node.
* Syncing with a node that holds many entries was slow: the time grew with the square of their number
  ([#90](https://github.com/ostinelli/syn/pull/90)).

### Changed
* Conflict resolution, order of the arguments. `resolve_registry_conflict/4` gets the two registrations in the same
  order on both nodes. The first one is the registration of the process running on the node whose name sorts first.
  In 3.4 the first one was the other node's and the second one the local node's. A custom resolution that relies on
  the position of the local process gives different results.
* Conflict resolution, who acts. The node whose process loses drops it and tells the other nodes. The node whose
  process wins does nothing, and the time of its registration doesn't change. In 3.4 that node gave the registration
  a new time and sent it again.
* Callbacks, when two nodes hold the same name. A node that runs neither process shows the most recent registration.
  If that one goes away, it shows the other one, and `on_process_registered/5` for it gets the same reason as
  `on_process_unregistered/5` for the one that went.
* Callbacks, when a node leaves. Its entries are out of the registry by the time `on_process_unregistered/5` runs for
  them. A lookup from the callback doesn't return them.
* Calls for a process on another node. The node that runs the process does the registration, update, unregistration,
  join or leave. The calling node applies the result in order with everything else that node sends it, before the
  call returns.
* Hidden nodes take no part in syncing. A call from a hidden node for a process on another node works, but the
  hidden node doesn't show the result.
* A node that stops reading from its connections, for example during a long pause, doesn't slow down what the other
  nodes send each other.
* When a scope process restarts, the other nodes drop the data of the old one as soon as the new one contacts them.
* Tested on OTP 27, 28 and 29.
