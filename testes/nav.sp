#include <ff2_bot_brain.sp>
native void print(const char[] msg);
native void printnum(int v);
native int StartIndex();
public int main()
{
    bool loaded=ParseTF(view_as<File>(1),view_as<StringMap>(2));
    if (!loaded) {print("REJECT\n");return 2;}
    print("OK nodes=");printnum(nodes);
    print("edges=");printnum(edges);
    int paths;
    now=1.0;
    team[1]=2;
    // Directed connectivity from the RED spawn in the verified embedded alias.
    if (nodes==238 && edges==945)
    {
        pos[1][0]=896.0;
        pos[1][1]=-192.0;
        pos[1][2]=-31.0;
        if (!ConnectedSet(1) || floodFrom!=3) return 3;
        int sample[]={86,15,215,215,215,162,162,162,12,12,13,13,98,100,204,204,1,2,2,1,
                      86,15,204,13,12,99,154,154,154,154};
        int reachableAmmo, reachableHP;
        for (int k; k<sizeof(sample); k++)
        {
            bool expected=!(k>=2 && k<=7) && k<26;
            if ((floodMark[sample[k]]==floodID)!=expected) return 4;
            if (Search(1,3,sample[k],0,0.0)!=expected) return 5;
            if (expected)
            {
                if (k<20) reachableAmmo++; else reachableHP++;
            }
        }
        print("desk ammo=");printnum(reachableAmmo);
        print("desk kits=");printnum(reachableHP);
    }
    print("results=");
    int first=StartIndex();
    for (int n=first; n<nodes && n<first+7*24; n+=7)
        if (Search(1,n,nodes-n+1,0,0.0)) { paths++; print("1"); } else print("0");
    print("\n");
    print("paths=");printnum(paths);
    return 0;
}
