
#!/usr/bin/env python3

import argparse
import ssl

import vsanapiutils
from pyVim.connect import Disconnect, SmartConnect
from pyVmomi import vim


def set_vsan_object_policy(vcenter, user, password, cluster_name, object_uuid, policy_id):
    context = ssl._create_unverified_context()
    si = SmartConnect(host=vcenter, user=user, pwd=password, sslContext=context)
    content = si.RetrieveContent()

    cluster = get_cluster(content, cluster_name)
    if not cluster:
        raise Exception(f"Cluster '{cluster_name}' not found")

    api_version = vsanapiutils.GetLatestVmodlVersion(vcenter, 443)
    vcMos = vsanapiutils.GetVsanVcMos(si._stub, context=context, version=api_version)
    vsan_obj_sys = vcMos.get('vsan-cluster-object-system')
    if not vsan_obj_sys:
        raise Exception("vsan-cluster-object-system not found in vcMos")

    profile = vim.vm.DefinedProfileSpec(profileId=policy_id)

    try:
        result = vsan_obj_sys.SetVsanObjectPolicy(cluster=cluster, vsanObjectUuid=object_uuid, profile=profile)
        print(f"SetVsanObjectPolicy result: {result}")
        if result:
            print("Policy applied successfully")
        else:
            print("Failed to apply policy (API returned False or None)")
    except Exception as e:
        print("Exception occurred while applying policy:")
        print(e)
        import traceback
        traceback.print_exc()

def get_cluster(content, cluster_name):
    for datacenter in content.rootFolder.childEntity:
        for c in datacenter.hostFolder.childEntity:
            if c.name == cluster_name:
                return c
    return None


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Apply vSAN policy to vSAN object using pyVmomi.")
    parser.add_argument('--vcenter', required=True, help='vCenter hostname or IP')
    parser.add_argument('--user', required=True, help='vCenter username')
    parser.add_argument('--password', required=True, help='vCenter password')
    parser.add_argument('--cluster', required=True, help='Cluster name')
    parser.add_argument('--object-uuid', required=True, help='vSAN object UUID')
    parser.add_argument('--policy-id', required=True, help='vSAN policy ID')
    args = parser.parse_args()

    set_vsan_object_policy(
        vcenter=args.vcenter,
        user=args.user,
        password=args.password,
        cluster_name=args.cluster,
        object_uuid=args.object_uuid,
        policy_id=args.policy_id
    )
