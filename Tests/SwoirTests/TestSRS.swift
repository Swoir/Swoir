import Foundation

/// The start of Aztec's SRS in a local `.dat` file. The framework reads the SRS from a path and
/// cannot download it, so the tests fetch the points they need.
enum TestSRS {
    /// The path of a `.dat` file with enough points for circuits of up to `circuitSize` gates.
    static func path(circuitSize: UInt32) throws -> String {
        var subgroupSize: UInt32 = 1
        while subgroupSize < circuitSize {
            subgroupSize <<= 1
        }
        let byteCount = Int(subgroupSize + 1) * 64

        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("swoir_tests_g1_\(byteCount).dat")
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
        if attributes?[.size] as? Int == byteCount {
            return file.path
        }

        var request = URLRequest(url: URL(string: "https://crs.aztec.network/g1.dat")!)
        request.setValue("bytes=0-\(byteCount - 1)", forHTTPHeaderField: "Range")

        var result: Result<Data, Error> = .failure(URLError(.unknown))
        let done = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: request) { data, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if let data = data, (200...299).contains(status), data.count >= byteCount {
                result = .success(data.prefix(byteCount))
            } else {
                result = .failure(error ?? URLError(.badServerResponse))
            }
            done.signal()
        }.resume()
        done.wait()

        try result.get().write(to: file, options: .atomic)
        return file.path
    }
}
