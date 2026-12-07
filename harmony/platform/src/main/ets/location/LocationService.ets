import { common } from '@kit.AbilityKit';
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { geoLocationManager } from '@kit.LocationKit';
import { formatAddress } from 'domain';

/**
 * 位置附加（任务 7.9）：申请定位权限、取当前位置、逆地理编码成地址；
 * 地址取不到时用坐标兜底（`coordinatesText`）。打开地图由界面层拼 Want。需要系统能力，只能在设备上验证。
 */

const LOCATION_PERMISSIONS: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION'];

/** 一次定位的结果。 */
export class LocatedPosition {
  latitude: number = 0;
  longitude: number = 0;
  /** 逆地理编码得到的地址；取不到时是坐标文本。 */
  address: string = '';
}

/** 申请定位权限，返回是否已授权。 */
export async function requestLocationPermission(context: common.Context): Promise<boolean> {
  const manager = abilityAccessCtrl.createAtManager();
  const result = await manager.requestPermissionsFromUser(context, LOCATION_PERMISSIONS);
  return result.authResults.length > 0 && result.authResults[0] === 0;
}

/** 取当前位置；没有权限或定位失败时返回 null。 */
export async function getCurrentLocation(): Promise<LocatedPosition | null> {
  try {
    const request: geoLocationManager.CurrentLocationRequest = {
      priority: geoLocationManager.LocationRequestPriority.FIRST_FIX,
      scenario: geoLocationManager.LocationRequestScenario.UNSET,
      maxAccuracy: 100,
    };
    const location = await geoLocationManager.getCurrentLocation(request);
    const position = new LocatedPosition();
    position.latitude = location.latitude;
    position.longitude = location.longitude;
    position.address = await reverseGeocode(location.latitude, location.longitude);
    return position;
  } catch (error) {
    return null;
  }
}

/**
 * 逆地理编码：有完整地址行就用它，否则用“街道, 城市”；都取不到时返回空字符串。
 * 与安卓版一样，地址为空时由调用方用坐标兜底。
 */
export async function reverseGeocode(latitude: number, longitude: number): Promise<string> {
  try {
    const request: geoLocationManager.ReverseGeoCodeRequest = {
      latitude: latitude,
      longitude: longitude,
      maxItems: 1,
    };
    const addresses = await geoLocationManager.getAddressesFromLocation(request);
    if (addresses.length === 0) {
      return '';
    }
    const address = addresses[0];
    return formatAddress(address.placeName ?? null, address.roadName ?? null, address.locality ?? null);
  } catch (error) {
    return '';
  }
}

/** 打开地图查看坐标用的 Want 参数（Android 用 geo: 协议，鸿蒙用系统地图的查看动作）。 */
export function mapWant(latitude: number, longitude: number): Record<string, string> {
  const want: Record<string, string> = {};
  want['action'] = 'ohos.want.action.viewData';
  want['uri'] = `geo:${latitude},${longitude}?q=${latitude},${longitude}`;
  return want;
}
