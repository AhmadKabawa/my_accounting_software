import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:decimal/decimal.dart';

ReorderScope fixtureScope({bool manage=true,bool read=true,bool purchase=true})=>ReorderScope(AccessSnapshot(
  userId:'u',username:'operator',email:null,isSuperAdmin:false,roles:[],
  permissions:{if(read)ReorderScope.read,if(manage)ReorderScope.manage,if(purchase)ReorderScope.purchase,
    const Permission('costs.view')},
  branches:const [
    AccessBranch(id:10,code:'A',name:'A',canView:true,canOperate:true),
    AccessBranch(id:20,code:'B',name:'B',canView:true,canOperate:false),
  ],
  warehouses:const [
    AccessWarehouse(id:1,code:'A1',name:'Warehouse A',type:'GENERAL',branchId:10,isSellable:true),
    AccessWarehouse(id:2,code:'B1',name:'Warehouse B',type:'GENERAL',branchId:20,isSellable:true),
    AccessWarehouse(id:3,code:'C1',name:'Central',type:'CENTRAL',branchId:null,isSellable:true),
    AccessWarehouse(id:4,code:'A2',name:'Warehouse A2',type:'GENERAL',branchId:10,isSellable:true),
  ],posTerminals:[]));
ReorderLevel row({int id=1,int warehouse=1,String? min='5',String? order,
  String available='2',String incoming='1',bool below=true,bool active=true})=>ReorderLevel(
    variantId:id,warehouseId:warehouse,productId:40,product:'Product name',sku:'SKU-$id',
    variant:'Blue / M',color:'Blue',size:'M',onHand:Decimal.parse(available),reserved:Decimal.zero,
    available:Decimal.parse(available),incoming:Decimal.parse(incoming),below:below,active:active,
    minimum:ReorderLevel.quantity(min),reorder:ReorderLevel.quantity(order));
