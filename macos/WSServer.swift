// WSServer.swift
// WebSocket server utilizing Apple's Network.framework.

import Foundation
import Network

class WSServer {
    private var listener: NWListener?
    private var activeConnections: [UUID: NWConnection] = [:]
    
    var onMessageReceived: ((Data) -> Void)?
    var onClientConnected: (() -> Void)?
    var onClientDisconnected: (() -> Void)?
    
    init(port: UInt16 = 8080) {
        setupListener(port: port)
    }
    
    private func setupListener(port: UInt16) {
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        
        let wsOptions = NWProtocolWebSocket.Options()
        wsOptions.autoReplyPing = true
        parameters.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)
        
        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            print("Invalid port number: \(port)")
            return
        }
        
        do {
            listener = try NWListener(using: parameters, on: nwPort)
        } catch {
            print("Failed to create NWListener: \(error)")
            return
        }
        
        listener?.newConnectionHandler = { [weak self] connection in
            self?.handleNewConnection(connection)
        }
        
        listener?.stateUpdateHandler = { state in
            switch state {
            case .ready:
                print("WebSocket Server listening on port \(port)")
            case .failed(let error):
                print("Server failed with error: \(error)")
            case .cancelled:
                print("Server cancelled")
            default:
                break
            }
        }
    }
    
    func start() {
        listener?.start(queue: .main)
    }
    
    func stop() {
        listener?.cancel()
        for connection in activeConnections.values {
            connection.cancel()
        }
        activeConnections.removeAll()
    }
    
    private func handleNewConnection(_ connection: NWConnection) {
        let id = UUID()
        activeConnections[id] = connection
        
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                print("Client connected: \(connection.endpoint)")
                self?.onClientConnected?()
                self?.receiveNextMessage(on: connection, id: id)
            case .failed(let error):
                print("Connection failed for \(connection.endpoint): \(error)")
                self?.removeConnection(id: id)
            case .cancelled:
                print("Connection cancelled for \(connection.endpoint)")
                self?.removeConnection(id: id)
            default:
                break
            }
        }
        
        connection.start(queue: .main)
    }
    
    private func receiveNextMessage(on connection: NWConnection, id: UUID) {
        connection.receiveMessage { [weak self] data, context, isComplete, error in
            if let error = error {
                print("Receive error: \(error)")
                self?.removeConnection(id: id)
                return
            }
            
            if let data = data, !data.isEmpty {
                self?.onMessageReceived?(data)
            }
            
            self?.receiveNextMessage(on: connection, id: id)
        }
    }
    
    private func removeConnection(id: UUID) {
        if activeConnections.removeValue(forKey: id) != nil {
            print("Client disconnected")
            onClientDisconnected?()
        }
    }
    
    func broadcast(binaryData: Data) {
        let metadata = NWProtocolWebSocket.Metadata(opcode: .binary)
        let context = NWConnection.ContentContext(identifier: "WSBinary", metadata: [metadata])
        
        for (id, connection) in activeConnections {
            connection.send(
                content: binaryData,
                contentContext: context,
                isComplete: true,
                completion: .contentProcessed({ [weak self] error in
                    if let error = error {
                        print("Failed to send frame to connection \(id): \(error)")
                        self?.removeConnection(id: id)
                    }
                })
            )
        }
    }
}
