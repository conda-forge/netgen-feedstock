"""Run under `mpiexec -n 3`: METIS must split a distributed mesh over the worker ranks."""
from mpi4py import MPI
from netgen.geom2d import unit_square
from pyngcore import MPI_Comm

import netgen.meshing as meshing

comm = MPI.COMM_WORLD
rank, size = comm.rank, comm.size
assert size == 3, size

ng_comm = MPI_Comm(comm)
if rank == 0:
    mesh = unit_square.GenerateMesh(maxh=0.1)
    total = len(mesh.Elements2D())
    mesh.Distribute(ng_comm)
    local = 0  # the master holds no elements after Distribute
else:
    mesh = meshing.Mesh.Receive(ng_comm)
    local = len(mesh.Elements2D())
    total = None

total = comm.bcast(total, root=0)
counts = comm.gather(local, root=0)
if rank == 0:
    assert counts[0] == 0, counts
    assert all(c > 0 for c in counts[1:]), counts
    assert sum(counts) == total, (counts, total)
    print("netgen MPI distribute check passed", counts, total)
