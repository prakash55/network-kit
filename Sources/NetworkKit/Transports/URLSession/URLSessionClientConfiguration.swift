//
//  URLSessionClientConfiguration.swift
//  NetworkKit
//
//  Created by Prakash on 05/08/25.
//

public struct URLSessionClientConfiguration {
    
    public static let `default` = URLSessionClientConfiguration()

    private init() {}
     // MARK: - Internal state (private)

     public fileprivate(set) var sessionConfiguration: URLSessionConfiguration = .default
     public fileprivate(set) var defaultHeaders: [String: String] = [:]
     public fileprivate(set) var requestTimeout: TimeInterval = 60
}

extension URLSessionClientConfiguration {
    
    public static let custom =  {
        {
            var configuration = URLSessionClientConfiguration()
            configuration.sessionConfiguration = URLSessionConfiguration.ephemeral
            return configuration
        }
    }
}
