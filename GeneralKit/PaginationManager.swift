//
//  PaginationManager.swift
//  GeneralKit
//
//  Created by Salah on 10/1/22.
//

import Foundation
import Alamofire
import ObjectMapper
import AlamofireObjectMapper
import SwiftUtility

public protocol PaginationManagerProtocol:NSObjectProtocol{
var hasNextPage:Bool{get}
var isLoading:Bool{get}
var showLoader:Bool{get set}
//var UICurrentPage:Int?{get}
func loadNextPage()
func start();
}

public class PaginationManager<T:Mappable>:NSObject,ObservableObject,PaginationManagerProtocol{
    public typealias CheckPagainatorHandler = (PaginationManager<T>,RequestOperationBuilder<T>.FinishData?) -> Bool;
    public typealias CurrentPageHandler = (PaginationManager<T>,RequestOperationBuilder<T>.FinishData?) -> Int;
    public typealias RequestOperationSettingsHandler = (RequestOperationBuilder<T>)->Void

    var baseRequest:BaseRequest?
    var responseHandler:RequestOperationBuilder<T>.FinishHandler?
    public var offset : Int?{
        return baseRequest?.offset
    }
    public var limit : Int?{
        return baseRequest?.limit
    }
    public private(set) var requestBuilder:RequestOperationBuilder<T> = RequestOperationBuilder<T>.init(){
        didSet{
            self.requestOperationSettingsHandler?(requestBuilder);
        }
    }
    var testHandler:RequestOperationBuilder<T>.FinishHandler?
    public var showLoader:Bool=true{
        didSet{
            self.requestBuilder.showLoader=showLoader
        }
    }

    public var hasNextPage:Bool=false
    @Published public var isLoading:Bool=false
   
    public func isLoadingNow()->Bool{
        if self.requestBuilder.dataRequest  == nil{return false;}
        return true;
    }
    private var hasPreviousPage:Bool=false
    public var currentPage:Int?

    private var hasPreviousPageHandler:CheckPagainatorHandler?
    public var hasNextPageHandler:CheckPagainatorHandler?
    public var currentPageHandler:CurrentPageHandler?
    public var requestOperationSettingsHandler:RequestOperationSettingsHandler?
    public var encoding:ParameterEncoding =  URLEncoding.default

    public func getOffsetValue(limit:Int?)->Int?{
        if let limit:Int=limit,
           let currentPage:Int = currentPage{
            return (currentPage - 1) * limit
        }
        return nil
    }
    static public func getPageValueFrom(offset:Int,limit:Int)->Int?{
     return  (offset/limit)+1
    }
    public override init() {
        super.init()
    }
    // for refresh
    public func start(){
        self.isLoading=true
        if self.requestBuilder.dataRequest != nil {
            self.requestBuilder.dataRequest?.cancel();
        }
        self.currentPage=1;
        self.paginatorRequest();
    }
    public func loadNextPage(){
        if self.hasNextPage {
            self.currentPage! += 1
            self.paginatorRequest();
        }
    }
    private func loadPreviousPage(){
        if  self.hasPreviousPage {
            self.currentPage! -= 1
            self.paginatorRequest();
        }
    }
    private func paginatorRequest(){
        self.requestBuilder = RequestOperationBuilder<T>.init();
        self.requestBuilder.encoding=self.encoding
        self.requestBuilder.showLoader = self.showLoader
        self.baseRequest?.page=self.currentPage?.bs_string ?? "1"
        self.baseRequest?.offset=self.getOffsetValue(limit:self.baseRequest?.limit)
        if let baseRequest:BaseRequest = self.baseRequest{
            self.requestBuilder.baseRequest(baseRequest);
        }
        self.requestBuilder.responseHandler {[weak self] response in
            self?.hasNextPage = self?.hasNextPageHandler?(self!,response) ?? false
            self?.hasPreviousPage = self?.hasPreviousPageHandler?(self!,response) ?? false
            self?.responseHandler?(response);
            self?.currentPage = self?.currentPageHandler?(self!,response);
            self?.isLoading=false
        }
        self.requestBuilder.build();
        self.requestBuilder.execute();
    }
    @discardableResult public func requestOperationSettingsHandler(_ requestOperationSettingsHandler:@escaping RequestOperationSettingsHandler)->Self{
        self.requestOperationSettingsHandler=requestOperationSettingsHandler;
        return self
    }
    @discardableResult private func hasPreviousPageHandler(_ hasPreviousPageHandler:@escaping CheckPagainatorHandler)->Self{
        self.hasPreviousPageHandler=hasPreviousPageHandler;
        return self
    }
    @discardableResult public func hasNextPageHandler(_ hasNextPageHandler:@escaping CheckPagainatorHandler)->Self{
        self.hasNextPageHandler=hasNextPageHandler;
        return self
    }
    @discardableResult public func currentPageHandler(_ currentPageHandler:@escaping CurrentPageHandler)->Self{
        self.currentPageHandler=currentPageHandler;
        return self
    }
    @discardableResult public func baseRequest(_ baseRequest:BaseRequest)->Self{
        self.baseRequest=baseRequest;
        return self
    }
    @discardableResult public func responseHandler(_ responseHandler:RequestOperationBuilder<T>.FinishHandler?)->Self{
        self.responseHandler=responseHandler;
        return self
    }
    @discardableResult public func encoding(_ encoding:ParameterEncoding)->Self{
        self.encoding=encoding;
        return self;
    }
}


