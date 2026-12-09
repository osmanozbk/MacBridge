# Development rules

- Read README.md first for product context, then the docs relevant to the change.
- The Mac is the host/sender; Windows receives and displays video. Do not reverse the direction.
- Both apps can be developed in this repository. A Windows build is not equivalent to running the real Windows UI/decoder.
- 50–60 FPS is sufficient at this stage. Do not increase resource consumption to force a constant 60 FPS. Low Mac battery, CPU and memory cost comes first; expanding the frame window is not a priority.
- Treat low resource use as a core requirement. Use the comparison method in docs/performance.md for performance changes.
- Initial pairing may use the existing local UKEY2 component, when no shared native solution is available. Keep the pinned native mTLS video path. Sources, commits and licenses are recorded in pairing/README.md.
- Use Apple/Microsoft system frameworks. Do not add third-party runtime packages, cloud services, telemetry or remote updates without a new user decision.
- Keep it simple. Do not add speculative protocol abstractions, DI containers, repository layers, service projects or shared packages. Split concrete code by actual responsibility.
- Keep video frames out of UI state. Do not add unbounded queues, a Task per frame, encoding on the main thread or continuous polling.
- Do not design encryption algorithms or a custom cryptographic pairing protocol. Never disable certificate validation.
- Isolate private CGVirtualDisplay usage. Fail clearly and release resources when an API is missing or fails. Do not claim unsupported releases work.
- Do not describe planned features as implemented. Never report unmeasured CPU, RAM, battery or latency values as results.
- Test real risks in new logic, especially parsing boundaries, authorization and resource lifetime. Avoid superficial tests that mirror a simple UI skeleton.
- Preserve existing formatting outside the change and complete the relevant build/validation. A Mac cross-build does not count as a Windows execution check.
- Documentation and code names are English. Apps default to English and provide Turkish localization. Update related docs with substantial changes.
- Keep documentation focused on current usage, architecture and maintenance. Put routine validation in pull requests or release notes; do not add per-task diaries or reports unless requested.
- Do not commit raw logs, measurements, credentials, personal device names, home-directory paths or live LAN details. Use synthetic fixtures and keep generated diagnostic output under ignored build directories.
