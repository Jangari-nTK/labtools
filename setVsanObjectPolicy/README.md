# setVsanObjectPolicy.py

Apply a vSAN storage policy to a specific vSAN object using Python and pyVmomi.

## Usage

Run the script with the following arguments:

```sh
python setVsanObjectPolicy.py \
  --vcenter <vcenter_host_or_ip> \
  --user <username> \
  --password <password> \
  --cluster <cluster_name> \
  --object-uuid <vsan_object_uuid> \
  --policy-id <vsan_policy_id>
```

**Example:**

```sh
python setVsanObjectPolicy.py \
  --vcenter vcsa.jangari.lab \
  --user administrator@vsphere.local \
  --password 'VMware1!' \
  --cluster vSAN-Cluster \
  --object-uuid fee08c68-8c08-f75a-ae42-a8a159d71789 \
  --policy-id aa6d5a82-1c88-45da-85d3-3d74b91a5bad
```

## Arguments

- `--vcenter` : vCenter hostname or IP address
- `--user` : vCenter username
- `--password` : vCenter password
- `--cluster` : Name of the vSAN cluster
- `--object-uuid` : UUID of the vSAN object to modify
- `--policy-id` : Storage policy ID to apply
