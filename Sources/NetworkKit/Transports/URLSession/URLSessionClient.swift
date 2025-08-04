import Foundation
import Combine

internal final class URLSessionClient: NetworkClient {
    
    private let session: URLSession
    private let configuration: URLSessionClientConfiguration

    init(configuration: URLSessionClientConfiguration = URLSessionClientConfiguration.default) {
            self.configuration = configuration
            self.session = URLSession(configuration: configuration.sessionConfiguration)
        }
    func request<U: NetworkResponse>(
        endpoint: any NetworkEndPoint
    ) async throws -> U {
        do {
            var request = try buildRequest(endpoint: endpoint, sessionConfiguration: configuration)
            
          //  request = applyRequestInterceptors(request, for: endpoint)
            
        //    let cacheKey = request.url?.absoluteString ?? ""
            
//            if let cache, let cachedData = cache.get(for: cacheKey) {
//                return try decodeResponse(cachedData, as: U.self)
//            }
            
            let (data, response) = try await session.data(for: request)
            
         //   try applyResponseInterceptors(response: response, data: data, for: endpoint)
            
//            if let cache {
//                cache.set(data, for: cacheKey)
//            }
            
            return try decodeResponse(data, as: U.self)
        }catch {
            print(error)
            throw error
        }
    }
    
    func request<U: NetworkResponse, D: NetworkResponseDelegate> (
        endpoint: NetworkEndPoint,
        delegate: D
    ) where D.ResponseType == U {
        Task {
            do {
                let response: U = try await request(
                    endpoint: endpoint
                )
                delegate.didReceive(response: response)
            } catch let error as NetworkError {
                delegate.didReceiveError(error: error)
            } catch {
                delegate.didReceiveError(error: .unknown)
            }
        }
    }
    
    func request<U: NetworkResponse>(
        endpoint: NetworkEndPoint,
        completion: @escaping (Result<U, NetworkError>) -> Void)
    {
        Task {
            do {
                let result: U = try await request(
                    endpoint: endpoint
                )
                completion(.success(result))
            } catch let error as NetworkError {
                completion(.failure(error))
            } catch {
                completion(.failure(.unknown))
            }
        }
    }
    
    func request<U: NetworkResponse>(
        endpoint: NetworkEndPoint
    ) -> AnyPublisher<U, NetworkError>{
        Future<U, NetworkError> { promise in
            self.request(
                endpoint: endpoint
            ) { result in
                promise(result)
            }
        }.eraseToAnyPublisher()
    }
    
    func request<U: NetworkResponse>(
        endpoint: NetworkEndPoint
    ) -> Result<U, NetworkError> {
        do {
            let value : U = try awaitResult {
                try await self.request(
                    endpoint: endpoint
                )
            }
            return .success(value)
        } catch let error as NetworkError {
            return .failure(error)
        } catch {
            return .failure(.unknown)
        }
    }
    
    private func buildRequest(endpoint: NetworkEndPoint,sessionConfiguration :  URLSessionClientConfiguration) throws -> URLRequest {
        guard var components = URLComponents(string: endpoint.baseUrl + endpoint.path) else {
            throw NetworkError.invalidURL
        }
        components.queryItems = endpoint.queryItems?.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = components.url else { throw NetworkError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.timeoutInterval = sessionConfiguration.requestTimeout
        
        if let body = endpoint.body {
            request.httpBody = try JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            sessionConfiguration.defaultHeaders.forEach{ key, value in
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        
        return request
    }
    
//    private func applyRequestInterceptors(_ request: URLRequest, for endpoint: NetworkEndPoint) -> URLRequest {
//        requestInterceptors?.reduce(request) { current, interceptor in
//            interceptor.intercept(current, for: endpoint)
//        } ?? request
//    }
//    
//    private func applyResponseInterceptors(response: URLResponse?, data: Data?, for endpoint: NetworkEndPoint) throws {
//        guard let responseInterceptors = responseInterceptors else { return }
//        for interceptor in responseInterceptors {
//            switch interceptor.intercept(response: response, data: data, for: endpoint) {
//                case .success: continue
//                case .failure(let error): throw error
//            }
//        }
    }
    
    private func decodeResponse<U : Codable>(_ data: Data, as type: U.Type) throws -> U where U: Decodable {
        do {
            return try JSONDecoder().decode(U.self, from: data)
        } catch {
            throw NetworkError.decodingFailed(error)
        }
    }
    
    private func awaitResult<T>(_ work: @escaping () async throws -> T) throws -> T {
        var result: Result<T, Error>?
        let semaphore = DispatchSemaphore(value: 0)
        
        Task {
            do {
                let value = try await work()
                result = .success(value)
            } catch {
                result = .failure(error)
            }
            semaphore.signal()
        }
        
        semaphore.wait()
        switch result {
            case .success(let value): return value
            case .failure(let error): throw error
            case .none: throw NetworkError.unknown
        }
    }


   

