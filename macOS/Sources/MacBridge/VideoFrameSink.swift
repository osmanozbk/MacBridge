import CoreMedia

/// The encoder's existing single-frame credit, shared by the two concrete transports.
protocol VideoFrameSink: AnyObject, Sendable {
    var collectTimings: Bool { get }
    var hasReservedFrame: Bool { get }
    func setCreditHandler(_ handler: @escaping @Sendable () -> Void)
    func reserveFrame() -> UInt64?
    func releaseFrame(_ ticket: UInt64)
    func submit(_ sample: CMSampleBuffer, ticket: UInt64)
}
