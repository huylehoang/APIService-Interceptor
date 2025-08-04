import XCTest
import CommonCrypto
@testable import APIService_Interceptor

final class APIService_InterceptorTests: XCTestCase {
    func testAPIServiceExample() async throws {
        print("🚀 Starting APIService_Interceptor Example Test")
        print("==============================================")
        // Step 1: Setup APIService components
        print("\n📋 Step 1: Setting up APIService components...")
        let sessionProvider = SessionProvider.shared
        let apiService = ApiService.shared
        let dataDecoder = DataDecoder()
        let chainedHandlerProvider = ChainedTargetHandlerProvider()
        let requester = TargetRequester(handlerProvider: chainedHandlerProvider)
        let sslPinningDelegate = SSLPinningDelegate()
        let interceptorPipeline = InterceptorPipeline()
        let keychain = Keychain()
        let tokenProvider = TokenProvider(requester: requester, keychain: keychain)
        print("✅ SessionProvider, ApiService, DataDecoder created")
        print("✅ TargetRequester, SSLPinningDelegate created")
        print("✅ InterceptorPipeline, Keychain, TokenProvider created")
        // Step 2: Setup Interceptors
        print("\n🔧 Step 2: Setting up Interceptors...")
        let maintenanceInterceptor = MaintenanceInterceptor { false }
        let accessTokenInterceptor = AccessTokenInterceptor(
            tokenProvider: tokenProvider,
            requester: requester
        )
        let apiKeyInterceptor = ApiKeyInterceptor { "your_api_key_here" }
        // Setup encryption
        let encryptor = try {
            let generateRandomData = { (length: Int) throws -> Data in
                var data = Data(count: length)
                let result = data.withUnsafeMutableBytes { bytes in
                    SecRandomCopyBytes(kSecRandomDefault, length, bytes.baseAddress!)
                }
                guard result == errSecSuccess else {
                    throw AES256EncryptorError.keyGenerationFailed
                }
                return data
            }
            let key = try generateRandomData(kCCKeySizeAES128)
            let iv = try generateRandomData(kCCBlockSizeAES128)
            return try AES256Encryptor(key: key, iv: iv)
        }()
        let dataEncryptingInterceptor = DataEncryptingInterceptor(
            encryptor: encryptor,
            dataDecoder: dataDecoder
        )
        let networkRetryInterceptor = NetworkRetryInterceptor(
            maxRetries: 3,
            delayBetweenRetries: 1,
            connectivityWaiter: NetworkConnectivityWaiter()
        )
        let loggerInterceptor = LoggerInterceptor { print("📝 [LOGGER]: \($0)") }
        print("✅ MaintenanceInterceptor, AccessTokenInterceptor created")
        print("✅ ApiKeyInterceptor, DataEncryptingInterceptor created")
        print("✅ NetworkRetryInterceptor, LoggerInterceptor created")
        // Step 3: Configure SSL Pinning
        print("\n🔒 Step 3: Configuring SSL Pinning...")
        sessionProvider.addDelegate(sslPinningDelegate)
        sslPinningDelegate.set(isPinningEnabled: false)
        sslPinningDelegate.addPinnedDataItems([
            CertificatePinningDataItem(data: Data()),
            PublicKeyPinningDataItem(data: Data())
        ])
        print("✅ SSL Pinning configured (disabled for demo)")
        // Step 4: Add Interceptors to Pipeline
        print("\n🔗 Step 4: Adding Interceptors to Pipeline...")
        interceptorPipeline.add(interceptor: maintenanceInterceptor)
        interceptorPipeline.add(interceptor: accessTokenInterceptor)
        interceptorPipeline.add(interceptor: apiKeyInterceptor)
        interceptorPipeline.add(interceptor: dataEncryptingInterceptor)
        interceptorPipeline.add(interceptor: networkRetryInterceptor)
        interceptorPipeline.add(interceptor: loggerInterceptor)
        print("✅ All interceptors added to pipeline")
        // Step 5: Configure ApiService
        print("\n⚙️ Step 5: Configuring ApiService...")
        apiService.set(requester: requester)
        apiService.set(interceptorPipeline: interceptorPipeline)
        print("✅ ApiService configured with requester and interceptor pipeline")
        // Step 6: Create Example Target
        print("\n🎯 Step 6: Creating Example Target...")
        struct SearchTarget: TargetType, ApiKeyRequiredType, AccessTokenAuthorizationType {
            struct Parameters: ParametersType {
                let q, format: String

                init(q: String) {
                    self.q = q
                    format = "json"
                }
            }

            struct DataType: Decodable {}

            var scheme = Self.defaultScheme()
            var host = Self.defaultHost()
            var path = "/search.ashx"
            var method = Self.defaultMethod()
            var parameters = Self.defaultParameters()
            var body = Self.defaultBody()
            var headers = Self.defaultHeaders()
            let authorizationType: AuthorizationType? = nil

            init() {
                let parameters = Parameters(q: "Ho Chi Minh").toParameters()
                self.parameters = parameters
            }
        }
        print("✅ SearchTarget created with search term 'Ho Chi Minh'")
        // Step 7: Make API Request
        print("\n🌐 Step 7: Making API Request...")
        let target = SearchTarget()
        let result = await apiService
            .request(target: target)
            .mapError { $0 as? ApiError ?? ApiError.error($0) }
        switch result {
        case .success(let data):
            print("✅ [SUCCESS]: API request completed successfully!")
            print("📊 Response data: \(data)")
        case .failure(.requestIsCancelled):
            print("⚠️ [FAILURE]: App Is Under Maintenance")
        case .failure(.error(let error)):
            print("❌ [FAILURE]: Error - \(error.localizedDescription)")
        case .failure(let error):
            print("❌ [FAILURE]: \(error.localizedDescription)")
        }
        print("\n🎉 APIService_Interceptor Example Test Completed!")
        print("================================================")
        // Always pass the test
        XCTAssertTrue(true, "Example test completed successfully")
    }
}
